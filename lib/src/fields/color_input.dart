import 'dart:async';
import 'dart:math' as math;

import 'package:nocterm/nocterm.dart';

import '../core/field_shell.dart';
import '../core/form_controller.dart';
import '../core/form_field.dart';
import 'color_fields.dart';

/// The explicit notation edited by a [ColorInput].
enum ColorInputMode {
  /// Fixed `#rrggbb` hexadecimal input.
  hex6,

  /// Fixed `#rrggbbaa` hexadecimal input.
  hex8,

  /// Numeric red, green, and blue channels.
  rgb,

  /// Numeric hue, saturation, and lightness channels.
  hsl,
}

/// A typed color entry field using explicit structural notations.
///
/// Hexadecimal modes use fixed-width masks. RGB and HSL modes edit constrained
/// numeric channels. Complete input emits [RgbColor]; blank or incomplete input
/// emits null. Accepted hexadecimal digits are ASCII `0-9`, `a-f`, and `A-F`.
///
/// ### Basic usage (`label`)
///
/// ```dart
/// const ColorInput(label: 'brand color');
/// ```
///
/// ### Notation (`mode`)
///
/// ```dart
/// const ColorInput(
///   label: 'brand color',
///   mode: ColorInputMode.rgb,
/// );
/// ```
///
/// ### Seed a color (`initialValue`)
///
/// ```dart
/// const ColorInput(
///   label: 'brand color',
///   initialValue: RgbColor(102, 51, 153),
/// );
/// ```
///
/// ### Change notification (`onChanged`)
///
/// The callback receives null for blank or incomplete input:
///
/// ```dart
/// ColorInput(
///   label: 'brand color',
///   onChanged: (color) => print('color changed: $color'),
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const ColorInput(label: 'brand color', standaloneFocused: false);
/// ```
class ColorInput extends StatefulFormField {
  const ColorInput({
    super.key,
    required super.label,
    super.explanation,
    super.standaloneFocused,
    this.mode = ColorInputMode.hex6,
    this.initialValue,
    this.onChanged,
  });

  /// The explicit notation edited by this instance.
  final ColorInputMode mode;

  /// Initial typed color seed.
  final RgbColor? initialValue;

  /// Called when the typed-or-null color answer changes.
  final ValueChanged<RgbColor?>? onChanged;

  @override
  State<ColorInput> createState() => ColorInputState();
}

/// State for [ColorInput].
class ColorInputState extends FormFieldState<ColorInput> {
  var _hexDigits = '';
  late List<String> _channels;
  var _activeChannel = 0;
  String? _rejectionFeedback;
  Timer? _feedbackTimer;
  RgbColor? _lastEmittedValue;
  var _hasEmittedValue = false;

  /// The hexadecimal digits without the implicit `#` mask prefix.
  String get hexDigits => _hexDigits;

  /// The visible numeric channel text for RGB or HSL modes.
  List<String> get channels => List.unmodifiable(_channels);

  /// The currently focused channel in channel modes.
  int get activeChannel => _activeChannel;

  /// The current structural rejection feedback, or null when inactive.
  String? get rejectionFeedback => _rejectionFeedback;

  int get _hexLength => component.mode == ColorInputMode.hex8 ? 8 : 6;

  List<int> get _channelMaximums => switch (component.mode) {
    ColorInputMode.rgb => const [255, 255, 255],
    ColorInputMode.hsl => const [359, 100, 100],
    _ => const [0, 0, 0],
  };

  /// The typed color answer, or null for blank or incomplete input.
  RgbColor? get value {
    switch (component.mode) {
      case ColorInputMode.hex6:
      case ColorInputMode.hex8:
        if (_hexDigits.length != _hexLength) return null;
        final rgbEnd = 6;
        final rgb = int.parse(_hexDigits.substring(0, rgbEnd), radix: 16);
        return RgbColor(
          (rgb >> 16) & 0xff,
          (rgb >> 8) & 0xff,
          rgb & 0xff,
          alpha: _hexLength == 8
              ? int.parse(_hexDigits.substring(6), radix: 16)
              : null,
        );
      case ColorInputMode.rgb:
        if (_channels.any((channel) => channel.isEmpty)) return null;
        return RgbColor(
          int.parse(_channels[0]),
          int.parse(_channels[1]),
          int.parse(_channels[2]),
        );
      case ColorInputMode.hsl:
        if (_channels.any((channel) => channel.isEmpty)) return null;
        return _hslToRgb(
          int.parse(_channels[0]),
          int.parse(_channels[1]),
          int.parse(_channels[2]),
        );
    }
  }

  @override
  Object? readValue() => value;

  @override
  String get controlKind => 'color input';

  @override
  FormFieldHelp get fieldHelp {
    final shape = switch (component.mode) {
      ColorInputMode.hex6 =>
        'Edits a 6-digit hexadecimal color (#RRGGBB); the answer is a color '
            'or null until all digits are entered.',
      ColorInputMode.hex8 =>
        'Edits an 8-digit hexadecimal color with alpha (#RRGGBBAA); the '
            'answer is a color or null until all digits are entered.',
      ColorInputMode.rgb =>
        'Edits separate red, green, and blue channels (0-255); the answer '
            'is a color or null until every channel is complete.',
      ColorInputMode.hsl =>
        'Edits separate hue, saturation, and lightness channels; the answer '
            'is a color or null until every channel is complete.',
    };
    return composeFieldHelp(
      explanation:
          '$shape Invalid digits and out-of-range channel values are '
          'rejected; Ctrl+U clears the color.',
      applicationExplanation: component.explanation,
      keys: const [
        FormKeyHelp(key: '0-9 a-f', description: 'Type hexadecimal digits'),
        FormKeyHelp(
          key: 'Left/Right',
          description: 'Move between color channels',
        ),
        FormKeyHelp(key: 'Up/Down', description: 'Adjust the focused channel'),
        FormKeyHelp(key: 'Ctrl+U', description: 'Clear the color'),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    _channels = List.filled(3, '');
    final initial = component.initialValue;
    if (initial != null) {
      switch (component.mode) {
        case ColorInputMode.hex6:
        case ColorInputMode.hex8:
          final hex = initial.toHex().substring(1);
          if (hex.length != _hexLength) {
            throw ArgumentError.value(
              initial,
              'initialValue',
              'alpha presence must match the configured hex mode',
            );
          }
          _hexDigits = hex;
        case ColorInputMode.rgb:
          _channels = ['${initial.red}', '${initial.green}', '${initial.blue}'];
        case ColorInputMode.hsl:
          _channels = _rgbToHslChannels(initial);
      }
    }
  }

  void _showRejection(String reason) {
    _feedbackTimer?.cancel();
    setState(() => _rejectionFeedback = 'rejected: $reason');
    _feedbackTimer = Timer(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      setState(() => _rejectionFeedback = null);
    });
  }

  void _emitIfChanged() {
    final next = value;
    if (!_hasEmittedValue || next != _lastEmittedValue) {
      _hasEmittedValue = true;
      _lastEmittedValue = next;
      component.onChanged?.call(next);
    }
  }

  bool _validHexText(String text) =>
      RegExp(r'^[0-9a-fA-F]*$').hasMatch(text) && text.length <= _hexLength;

  void _insertHex(String insertion) {
    final candidate = '$_hexDigits$insertion';
    if (!_validHexText(candidate)) {
      _showRejection('use exactly $_hexLength hexadecimal digits');
      return;
    }
    setState(() => _hexDigits = candidate);
    _emitIfChanged();
  }

  bool _validChannelText(String text, int channel) {
    if (!RegExp(r'^[0-9]{1,3}$').hasMatch(text)) return false;
    return int.parse(text) <= _channelMaximums[channel];
  }

  void _insertChannelDigit(String digit) {
    final channel = _activeChannel;
    final candidate = '${_channels[channel]}$digit';
    if (!_validChannelText(candidate, channel)) {
      _showRejection('channel value is outside its structural range');
      return;
    }
    setState(() => _channels[channel] = candidate);
    _emitIfChanged();
  }

  void _pasteChannels(String pasted) {
    final parts = pasted.split(',');
    if (parts.length == 3 &&
        parts.every((part) => RegExp(r'^[0-9]{1,3}$').hasMatch(part))) {
      var valid = true;
      for (var i = 0; i < 3; i++) {
        valid = valid && _validChannelText(parts[i], i);
      }
      if (!valid) {
        _showRejection('pasted channels are outside their structural ranges');
        return;
      }
      setState(() => _channels = parts);
      _emitIfChanged();
      return;
    }
    if (RegExp(r'^[0-9]+$').hasMatch(pasted)) {
      final channel = _activeChannel;
      final candidate = '${_channels[channel]}$pasted';
      if (_validChannelText(candidate, channel)) {
        setState(() => _channels[channel] = candidate);
        _emitIfChanged();
        return;
      }
    }
    _showRejection('the whole pasted color channels must fit the notation');
  }

  void _adjustChannel(int direction) {
    if (component.mode != ColorInputMode.rgb &&
        component.mode != ColorInputMode.hsl) {
      return;
    }
    final index = _activeChannel;
    final current = int.tryParse(_channels[index]) ?? 0;
    final next = (current + direction).clamp(0, _channelMaximums[index]);
    setState(() => _channels[index] = '$next');
    _emitIfChanged();
  }

  bool _handleKey(KeyboardEvent event) {
    if (event.matches(LogicalKey.keyU, ctrl: true)) {
      setState(() {
        _hexDigits = '';
        _channels = List.filled(3, '');
      });
      _emitIfChanged();
      return true;
    }
    if (event.matches(LogicalKey.keyV, ctrl: true)) {
      final pasted = ClipboardManager.paste() ?? '';
      if (component.mode == ColorInputMode.hex6 ||
          component.mode == ColorInputMode.hex8) {
        _insertHex(pasted);
      } else {
        _pasteChannels(pasted);
      }
      return true;
    }
    if (event.logicalKey == LogicalKey.backspace) {
      setState(() {
        if (component.mode == ColorInputMode.hex6 ||
            component.mode == ColorInputMode.hex8) {
          if (_hexDigits.isNotEmpty) {
            _hexDigits = _hexDigits.substring(0, _hexDigits.length - 1);
          }
        } else if (_channels[_activeChannel].isNotEmpty) {
          final channel = _channels[_activeChannel];
          _channels[_activeChannel] = channel.substring(0, channel.length - 1);
        } else if (_activeChannel > 0) {
          _activeChannel--;
        }
      });
      _emitIfChanged();
      return true;
    }
    if (component.mode == ColorInputMode.rgb ||
        component.mode == ColorInputMode.hsl) {
      if (event.logicalKey == LogicalKey.arrowLeft) {
        setState(() => _activeChannel = (_activeChannel + 2) % 3);
        return true;
      }
      if (event.logicalKey == LogicalKey.arrowRight) {
        setState(() => _activeChannel = (_activeChannel + 1) % 3);
        return true;
      }
      if (event.logicalKey == LogicalKey.arrowUp) {
        _adjustChannel(1);
        return true;
      }
      if (event.logicalKey == LogicalKey.arrowDown) {
        _adjustChannel(-1);
        return true;
      }
    }
    final character = event.character;
    if (character == null || character.isEmpty) return false;
    if (component.mode == ColorInputMode.hex6 ||
        component.mode == ColorInputMode.hex8) {
      if (character == '#' && _hexDigits.isEmpty) return true;
      _insertHex(character);
      return true;
    }
    if (RegExp(r'^[0-9]$').hasMatch(character)) {
      _insertChannelDigit(character);
    } else {
      _showRejection('use ASCII digits in color channels');
    }
    return true;
  }

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    super.dispose();
  }

  Component _editorText(TuiThemeData theme) {
    if (component.mode == ColorInputMode.hex6 ||
        component.mode == ColorInputMode.hex8) {
      return Text(
        '#${_hexDigits.padRight(_hexLength, '_')}',
        style: TextStyle(
          color: isFocused ? theme.primary : theme.onSurface,
          fontWeight: isFocused ? FontWeight.bold : FontWeight.normal,
        ),
      );
    }
    final labels = component.mode == ColorInputMode.rgb
        ? const ['r', 'g', 'b']
        : const ['h', 's', 'l'];
    return Row(
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const Text(' '),
          Text(
            '${labels[i]}:${_channels[i].padRight(3, '_')}',
            style: TextStyle(
              color: isFocused && _activeChannel == i
                  ? theme.primary
                  : theme.onSurface,
              fontWeight: isFocused && _activeChannel == i
                  ? FontWeight.bold
                  : FontWeight.normal,
            ),
          ),
        ],
      ],
    );
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final color = value;
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: _handleKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _editorText(theme),
            Text(
              'format: ${component.mode.name}',
              style: TextStyle(color: theme.outline),
            ),
            Row(
              children: [
                Text('preview ', style: TextStyle(color: theme.onBackground)),
                Text(
                  '    ',
                  style: TextStyle(
                    backgroundColor: color == null
                        ? theme.surface
                        : Color.fromARGB(
                            color.alpha ?? 255,
                            color.red,
                            color.green,
                            color.blue,
                          ),
                  ),
                ),
                Text(
                  ' ${color?.toHex() ?? 'incomplete'}',
                  style: TextStyle(color: theme.onBackground),
                ),
              ],
            ),
            if (_rejectionFeedback != null)
              Text(_rejectionFeedback!, style: TextStyle(color: theme.error)),
          ],
        ),
      ),
    );
  }
}

List<String> _rgbToHslChannels(RgbColor color) {
  final red = color.red / 255;
  final green = color.green / 255;
  final blue = color.blue / 255;
  final maximum = math.max(red, math.max(green, blue));
  final minimum = math.min(red, math.min(green, blue));
  final lightness = (maximum + minimum) / 2;
  if (maximum == minimum) {
    return ['0', '0', '${(lightness * 100).round()}'];
  }
  final delta = maximum - minimum;
  final saturation = lightness > 0.5
      ? delta / (2 - maximum - minimum)
      : delta / (maximum + minimum);
  double hue;
  if (maximum == red) {
    hue = (green - blue) / delta + (green < blue ? 6 : 0);
  } else if (maximum == green) {
    hue = (blue - red) / delta + 2;
  } else {
    hue = (red - green) / delta + 4;
  }
  hue /= 6;
  return [
    '${(hue * 360).round() % 360}',
    '${(saturation * 100).round()}',
    '${(lightness * 100).round()}',
  ];
}

RgbColor _hslToRgb(int hue, int saturation, int lightness) {
  final h = hue / 360;
  final s = saturation / 100;
  final l = lightness / 100;
  if (s == 0) {
    final gray = (l * 255).round();
    return RgbColor(gray, gray, gray);
  }
  double hueToRgb(double p, double q, double t) {
    var turn = t;
    if (turn < 0) turn += 1;
    if (turn > 1) turn -= 1;
    if (turn < 1 / 6) return p + (q - p) * 6 * turn;
    if (turn < 1 / 2) return q;
    if (turn < 2 / 3) return p + (q - p) * (2 / 3 - turn) * 6;
    return p;
  }

  final q = l < 0.5 ? l * (1 + s) : l + s - l * s;
  final p = 2 * l - q;
  return RgbColor(
    (hueToRgb(p, q, h + 1 / 3) * 255).round(),
    (hueToRgb(p, q, h) * 255).round(),
    (hueToRgb(p, q, h - 1 / 3) * 255).round(),
  );
}
