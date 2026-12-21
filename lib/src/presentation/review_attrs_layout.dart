import 'dart:math' as math;

import 'package:characters/characters.dart';

import '../utils/terminal_width.dart';
import 'review_value_codec.dart';

/// One static attrs row before width-dependent layout.
final class AttrsReviewRow {
  const AttrsReviewRow({
    required this.entry,
    required this.key,
    required this.value,
  });

  final ReviewAnswerEntry entry;
  final String key;
  final String value;
}

/// The rows and whole-review key-column measurement for one attrs document.
final class AttrsReviewRows {
  const AttrsReviewRows({required this.rows, required this.keyColumnWidth});

  final List<AttrsReviewRow> rows;
  final int keyColumnWidth;
}

AttrsReviewRows buildAttrsReviewRows(
  List<ReviewAnswerEntry> entries,
  String mask,
) {
  final renderedKeys = [
    for (final entry in entries) quoteAttrsScalar(entry.label),
  ];
  var keyColumnWidth = 0;
  for (final key in renderedKeys) {
    final width = terminalTextWidth(key);
    if (width > keyColumnWidth) {
      keyColumnWidth = width;
    }
  }
  return AttrsReviewRows(
    keyColumnWidth: keyColumnWidth,
    rows: [
      for (var i = 0; i < entries.length; i++)
        AttrsReviewRow(
          entry: entries[i],
          key: renderedKeys[i],
          value: entries[i].sensitive && shouldMaskSensitive(entries[i].value)
              ? quoteAttrsScalar(mask)
              : renderAttrsReviewValue(entries[i].value),
        ),
    ],
  );
}

List<String> layoutAttrsReviewLines(
  AttrsReviewRow row,
  int keyColumnWidth,
  int? width,
) {
  final compact =
      width != null &&
      (keyColumnWidth * 2 > width || width - (keyColumnWidth + 3) < 1);
  return compact
      ? _compactAttrsLines(row.key, row.value, width)
      : _wideAttrsLines(row.key, row.value, keyColumnWidth, width);
}

List<String> _wideAttrsLines(
  String key,
  String value,
  int keyColumnWidth,
  int? width,
) {
  final firstPrefix = '${padEndToTerminalWidth(key, keyColumnWidth)} = ';
  final continuationPrefix = ' ' * (keyColumnWidth + 3);
  if (width == null) {
    return ['$firstPrefix$value'];
  }
  final valueWidth = math.max(1, width - (keyColumnWidth + 3));
  final chunks = wrapTextToTerminalWidth(value, valueWidth);
  return [
    '$firstPrefix${chunks.first}',
    for (final chunk in chunks.skip(1)) '$continuationPrefix$chunk',
  ];
}

List<String> _compactAttrsLines(String key, String value, int? width) {
  if (width == null) {
    return ['$key=$value'];
  }
  final keyLimit = math.max(1, width - 2);
  final keyChunks = terminalTextWidth(key) <= keyLimit
      ? [key]
      : wrapTextToTerminalWidth(key, keyLimit);
  final lastKey = keyChunks.last;
  final valueStart = terminalTextWidth(lastKey) + 1;
  final valueWidth = math.max(1, width - valueStart);
  final chunks = wrapTextToTerminalWidth(value, valueWidth);
  return [
    for (final chunk in keyChunks.take(keyChunks.length - 1)) chunk,
    '$lastKey=${chunks.first}',
    for (final chunk in chunks.skip(1)) '${' ' * valueStart}$chunk',
  ];
}

String padEndToTerminalWidth(String text, int width) {
  final padding = width - terminalTextWidth(text);
  return padding <= 0 ? text : '$text${' ' * padding}';
}

List<String> wrapTextToTerminalWidth(String text, int width) {
  if (width <= 0) {
    return [text];
  }
  if (text.isEmpty) {
    return [''];
  }
  final chunks = <String>[];
  var current = StringBuffer();
  var currentWidth = 0;
  for (final grapheme in text.characters) {
    final graphemeWidth = terminalGraphemeWidth(grapheme);
    if (currentWidth + graphemeWidth > width && current.isNotEmpty) {
      chunks.add(current.toString());
      current = StringBuffer();
      currentWidth = 0;
    }
    current.write(grapheme);
    currentWidth += graphemeWidth;
  }
  if (current.isNotEmpty) {
    chunks.add(current.toString());
  }
  return chunks;
}
