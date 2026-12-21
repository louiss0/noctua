import 'dart:collection';
import 'dart:convert';

import '../fields/color_fields.dart';
import '../fields/date_time_fields.dart';
import '../fields/file_fields.dart';

/// One answer projected into a review surface.
final class ReviewAnswerEntry {
  const ReviewAnswerEntry({
    required this.label,
    required this.value,
    required this.sensitive,
    this.fieldSetIndex,
  });

  final String label;
  final Object? value;
  final bool sensitive;
  final int? fieldSetIndex;
}

String encodeReviewJson(List<ReviewAnswerEntry> entries, String mask) {
  final map = <String, Object?>{};
  final active = HashSet<Object>.identity();
  for (final entry in entries) {
    final value = entry.sensitive && shouldMaskSensitive(entry.value)
        ? mask
        : entry.value;
    map[entry.label] = _toJsonValue(value, active);
  }
  return const JsonEncoder.withIndent('  ').convert(map);
}

Object? _toJsonValue(Object? value, HashSet<Object> active) {
  return _walkReviewValue<Object?>(value, active, _jsonLeaf, (map, encode) {
    final result = <String, Object?>{};
    for (final entry in map.entries) {
      final key = entry.key;
      if (key is! String) {
        throw FormatException(
          'Cannot encode review map with non-string key: $key',
        );
      }
      result[key] = encode(entry.value);
    }
    return result;
  }, (iterable, encode) => [for (final item in iterable) encode(item)]);
}

_ReviewLeaf<Object?>? _jsonLeaf(Object? value) {
  if (value is Map || value is Iterable) {
    return null;
  }
  if (value == null || value is bool || value is String) {
    return _ReviewLeaf(value);
  }
  if (value is num) {
    if (value is double && !value.isFinite) {
      throw FormatException(
        'Cannot encode non-finite number in review: $value',
      );
    }
    return _ReviewLeaf(value);
  }
  final scalar = canonicalReviewScalarText(value);
  return _ReviewLeaf(scalar ?? value.toString());
}

void _enterContainer(Object container, HashSet<Object> active) {
  if (!active.add(container)) {
    throw FormatException('Cannot encode circular review value');
  }
}

bool shouldMaskSensitive(Object? value) {
  if (value == null || value == '') {
    return false;
  }
  if (value is Iterable && value.isEmpty) {
    return false;
  }
  if (value is Map && value.isEmpty) {
    return false;
  }
  return true;
}

String renderAttrsReviewValue(Object? value) {
  return _renderAttrsValue(value, HashSet<Object>.identity());
}

String _renderAttrsValue(Object? value, HashSet<Object> active) {
  return _walkReviewValue<String>(
    value,
    active,
    _attrsLeaf,
    (map, encode) {
      final rendered = <({String key, String value})>[];
      for (final entry in map.entries) {
        rendered.add((key: encode(entry.key), value: encode(entry.value)));
      }
      rendered.sort((a, b) {
        final byKey = a.key.compareTo(b.key);
        return byKey != 0 ? byKey : a.value.compareTo(b.value);
      });
      return quoteAttrsScalar(
        'map[${rendered.map((entry) => '${entry.key}:${entry.value}').join(' ')}]',
      );
    },
    (iterable, encode) => quoteAttrsScalar(
      '[${[for (final item in iterable) encode(item)].join(' ')}]',
    ),
  );
}

_ReviewLeaf<String>? _attrsLeaf(Object? value) {
  if (value is Map || value is Iterable) {
    return null;
  }
  if (value == null) {
    return const _ReviewLeaf('null');
  }
  if (value is bool) {
    return _ReviewLeaf(value ? 'true' : 'false');
  }
  if (value is num) {
    if (value is double && !value.isFinite) {
      throw FormatException(
        'Cannot render non-finite number in review: $value',
      );
    }
    return _ReviewLeaf(value.toString());
  }
  if (value is String) {
    return _ReviewLeaf(quoteAttrsScalar(value));
  }
  final scalar = canonicalReviewScalarText(value);
  return _ReviewLeaf(quoteAttrsScalar(scalar ?? value.toString()));
}

final class _ReviewLeaf<T> {
  const _ReviewLeaf(this.value);

  final T value;
}

typedef _ReviewLeafEncoder<T> = _ReviewLeaf<T>? Function(Object? value);
typedef _ReviewMapEncoder<T> = T Function(
  Map<dynamic, dynamic> map,
  T Function(Object? value) encode,
);
typedef _ReviewIterableEncoder<T> = T Function(
  Iterable<dynamic> iterable,
  T Function(Object? value) encode,
);

T _walkReviewValue<T>(
  Object? value,
  HashSet<Object> active,
  _ReviewLeafEncoder<T> leafEncoder,
  _ReviewMapEncoder<T> mapEncoder,
  _ReviewIterableEncoder<T> iterableEncoder,
) {
  final leaf = leafEncoder(value);
  if (leaf != null) {
    return leaf.value;
  }
  T encodeChild(Object? child) =>
      _walkReviewValue(child, active, leafEncoder, mapEncoder, iterableEncoder);
  if (value is Map) {
    return _encodeContainer(
      value,
      active,
      () => mapEncoder(value, encodeChild),
    );
  }
  if (value is Iterable) {
    return _encodeContainer(
      value,
      active,
      () => iterableEncoder(value, encodeChild),
    );
  }
  throw StateError('Review leaf encoder did not handle $value');
}

T _encodeContainer<T>(
  Object container,
  HashSet<Object> active,
  T Function() encode,
) {
  _enterContainer(container, active);
  try {
    return encode();
  } finally {
    active.remove(container);
  }
}

String? canonicalReviewScalarText(Object value) {
  if (value is DateTime) {
    return value.toIso8601String();
  }
  if (value is Date ||
      value is Time ||
      value is Month ||
      value is Week ||
      value is LocalDateTime) {
    return value.toString();
  }
  if (value is RgbColor) {
    return value.toHex();
  }
  if (value is FilePathValue) {
    return value.path;
  }
  return null;
}

bool _needsAttrsQuoting(String text) {
  if (text.isEmpty) {
    return true;
  }
  for (final rune in text.runes) {
    if (rune == 0x22 ||
        rune == 0x3D ||
        _isUnicodeWhitespace(rune) ||
        _isNonPrinting(rune)) {
      return true;
    }
  }
  return false;
}

String quoteAttrsScalar(String text) {
  if (!_needsAttrsQuoting(text)) {
    return text;
  }
  final buffer = StringBuffer('"');
  for (final rune in text.runes) {
    if (rune == 0x22) {
      buffer.write(r'\"');
    } else if (rune == 0x5C) {
      buffer.write(r'\');
    } else if (rune == 0x07) {
      buffer.write(r'\a');
    } else if (rune == 0x08) {
      buffer.write(r'\b');
    } else if (rune == 0x09) {
      buffer.write(r'\t');
    } else if (rune == 0x0A) {
      buffer.write(r'\n');
    } else if (rune == 0x0B) {
      buffer.write(r'\v');
    } else if (rune == 0x0C) {
      buffer.write(r'\f');
    } else if (rune == 0x0D) {
      buffer.write(r'\r');
    } else if (rune < 0x20 || rune == 0x7F) {
      buffer.write('\\x${rune.toRadixString(16).padLeft(2, '0')}');
    } else if (_isNonPrinting(rune) ||
        (_isUnicodeWhitespace(rune) && rune != 0x20)) {
      if (rune <= 0xFFFF) {
        buffer.write('\\u${rune.toRadixString(16).padLeft(4, '0')}');
      } else {
        buffer.write('\\U${rune.toRadixString(16).padLeft(8, '0')}');
      }
    } else {
      buffer.writeCharCode(rune);
    }
  }
  buffer.write('"');
  return buffer.toString();
}

bool _isUnicodeWhitespace(int rune) {
  return (rune >= 0x09 && rune <= 0x0D) ||
      rune == 0x20 ||
      rune == 0x85 ||
      rune == 0xA0 ||
      rune == 0x1680 ||
      (rune >= 0x2000 && rune <= 0x200A) ||
      rune == 0x2028 ||
      rune == 0x2029 ||
      rune == 0x202F ||
      rune == 0x205F ||
      rune == 0x3000;
}

bool _isNonPrinting(int rune) {
  return rune < 0x20 ||
      (rune >= 0x7F && rune <= 0x9F) ||
      (rune >= 0x200B && rune <= 0x200F) ||
      (rune >= 0x202A && rune <= 0x202E) ||
      (rune >= 0x2060 && rune <= 0x206F) ||
      (rune >= 0xFE00 && rune <= 0xFE0F) ||
      rune == 0xFEFF ||
      (rune >= 0xFFF9 && rune <= 0xFFFB) ||
      (rune >= 0xE0000 && rune <= 0xE007F);
}
