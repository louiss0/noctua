/// Numeric field components.
///
/// These fields own their editing and answer state. Numeric text inputs are
/// structurally constrained and emit typed-or-null values. Numeric controls
/// are intrinsically typed and emit `int` or finite `double` values.
library;

import 'dart:math' as math;

import 'package:nocterm/nocterm.dart';

import '../ascii/ascii_chrome.dart';
import '../ascii/ascii_skin.dart';
import '../ascii/ascii_treatments.dart';
import '../core/field_shell.dart';
import '../core/form_controller.dart';
import '../core/form_field.dart';
import '../core/structural_text_input_field.dart';

/// A constrained keyboard editor for canonical ASCII integer text.
///
/// The editing alphabet is ASCII digits plus one leading minus sign. Blank and
/// the transient `-` prefix remain editable, while complete input emits a typed
/// `int`. The field does not validate whether that integer is acceptable to
/// the consuming application's domain.
///
/// ### Basic usage (`label`)
///
/// ```dart
/// const IntegerInput(label: 'port');
/// ```
///
/// ### Seed text and placeholder (`initialValue`, `placeholder`)
///
/// ```dart
/// const IntegerInput(
///   label: 'port',
///   initialValue: '8080',
///   placeholder: '1-65535',
/// );
/// ```
///
/// ### Width and change notification (`width`, `onChanged`)
///
/// [onChanged] receives a typed integer for complete input and null for blank
/// or transient input:
///
/// ```dart
/// IntegerInput(
///   label: 'port',
///   width: 12,
///   onChanged: (port) => print('port changed: $port'),
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const IntegerInput(label: 'port', standaloneFocused: false);
/// ```
class IntegerInput extends StructuralTextInputField<int> {
  const IntegerInput({
    super.key,
    required super.label,
    super.explanation,
    super.standaloneFocused,
    super.initialValue,
    super.width,
    super.placeholder,
    super.onChanged,
  });

  @override
  String get formatHint => 'integer';

  @override
  String get rejectionReason =>
      'use ASCII digits with at most one leading minus';

  @override
  bool isPossibleText(String text) => RegExp(r'^-?[0-9]*$').hasMatch(text);

  @override
  int? parseCompleteText(String text) {
    if (!RegExp(r'^-?[0-9]+$').hasMatch(text)) return null;
    return int.tryParse(text);
  }

  @override
  State<IntegerInput> createState() => IntegerInputState();
}

/// State for [IntegerInput].
class IntegerInputState
    extends StructuralTextInputFieldState<int, IntegerInput> {
  @override
  String get controlKind => 'integer input';
}

/// A constrained keyboard editor for canonical ASCII decimal text.
///
/// The grammar permits digits, one leading minus, and at most one decimal
/// point. Transient prefixes remain editable; only text with digits on both
/// sides of any decimal point emits a typed `double`.
///
/// ### Basic usage (`label`)
///
/// ```dart
/// const DecimalInput(label: 'unit price');
/// ```
///
/// ### Seed text and placeholder (`initialValue`, `placeholder`)
///
/// ```dart
/// const DecimalInput(
///   label: 'unit price',
///   initialValue: '19.99',
///   placeholder: '0.00',
/// );
/// ```
///
/// ### Width and change notification (`width`, `onChanged`)
///
/// [onChanged] receives a typed finite double for complete input and null for
/// blank or transient input:
///
/// ```dart
/// DecimalInput(
///   label: 'unit price',
///   width: 14,
///   onChanged: (price) => print('price changed: $price'),
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const DecimalInput(label: 'unit price', standaloneFocused: false);
/// ```
class DecimalInput extends StructuralTextInputField<double> {
  const DecimalInput({
    super.key,
    required super.label,
    super.explanation,
    super.standaloneFocused,
    super.initialValue,
    super.width,
    super.placeholder,
    super.onChanged,
  });

  @override
  String get formatHint => 'decimal';

  @override
  String get rejectionReason =>
      'use ASCII digits, one leading minus, and at most one decimal point';

  @override
  bool isPossibleText(String text) {
    return RegExp(r'^-?(?:[0-9]+(?:\.[0-9]*)?)?$').hasMatch(text);
  }

  @override
  double? parseCompleteText(String text) {
    if (!RegExp(r'^-?(?:[0-9]+\.[0-9]+|[0-9]+)$').hasMatch(text)) {
      return null;
    }
    final value = double.tryParse(text);
    return value != null && value.isFinite ? value : null;
  }

  @override
  State<DecimalInput> createState() => DecimalInputState();
}

/// State for [DecimalInput].
class DecimalInputState
    extends StructuralTextInputFieldState<double, DecimalInput> {
  @override
  String get controlKind => 'decimal input';
}

/// A standalone, state-owning integer control.
///
/// The answer is always a typed `int`. ArrowUp/ArrowRight increment by
/// [step], ArrowDown/ArrowLeft decrement by [step], PageUp/PageDown use
/// [pageStep] (ten steps by default), and Home/End jump to configured inclusive
/// bounds. Adjustments snap to `minimum` (or zero) plus a whole number of
/// steps and clamp without wrapping.
///
/// ### Basic usage
///
/// ```dart
/// const IntegerField(label: 'retries');
/// ```
///
/// ### Starting value (`initialValue`)
///
/// ```dart
/// const IntegerField(label: 'retries', initialValue: 3);
/// ```
///
/// ### Inclusive bounds (`minimum`, `maximum`)
///
/// [minimum] and [maximum] clamp adjustments and enable Home/End jumping.
/// When [initialValue] is omitted, the field starts at [minimum]:
///
/// ```dart
/// const IntegerField(
///   label: 'retention days',
///   minimum: 7,
///   maximum: 365,
/// );
/// ```
///
/// ### Small and large increments (`step`, `pageStep`)
///
/// [step] controls Arrow keys and [pageStep] controls PageUp/PageDown
/// (defaulting to `step * 10`):
///
/// ```dart
/// const IntegerField(
///   label: 'batch size',
///   step: 5,
///   pageStep: 25,
/// );
/// ```
///
/// ### Visual track (`trackWidth`)
///
/// Supplying [trackWidth] renders a bounded 0–100 track by default; explicit
/// [minimum] and [maximum] replace those fallback bounds:
///
/// ```dart
/// const IntegerField(
///   label: 'completion',
///   minimum: 0,
///   maximum: 100,
///   trackWidth: 20,
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const IntegerField(label: 'retries', standaloneFocused: false);
/// ```
class IntegerField extends StatefulFormField {
  const IntegerField({
    super.key,
    required super.label,
    super.explanation,
    super.standaloneFocused,
    this.initialValue,
    this.minimum,
    this.maximum,
    this.step = 1,
    this.pageStep,
    this.trackWidth,
  }) : assert(step > 0, 'step must be positive'),
       assert(pageStep == null || pageStep > 0, 'pageStep must be positive'),
       assert(
         minimum == null || maximum == null || minimum <= maximum,
         'minimum must not exceed maximum',
       ),
       assert(trackWidth == null || trackWidth >= 2);

  /// Initial value seed; defaults to [minimum] when configured, otherwise 0.
  final int? initialValue;

  /// Optional inclusive lower bound.
  final int? minimum;

  /// Optional inclusive upper bound.
  final int? maximum;

  /// Small increment.
  final int step;

  /// Large increment; defaults to ten [step]s.
  final int? pageStep;

  /// Optional visual track width in terminal cells.
  final int? trackWidth;

  @override
  State<IntegerField> createState() => IntegerFieldState();
}

/// State for [IntegerField].
class IntegerFieldState extends FormFieldState<IntegerField> {
  late int _value = _normalizeInitial();

  /// The current typed integer answer.
  int get value => _value;

  @override
  Object? readValue() => _value;

  @override
  String get controlKind => 'integer control';

  @override
  FormFieldHelp get fieldHelp => composeFieldHelp(
    explanation: _builtInHelpExplanation(),
    applicationExplanation: component.explanation,
    keys: const [
      FormKeyHelp(key: 'Arrow keys', description: 'Step the value'),
      FormKeyHelp(
        key: 'PageUp/PageDown',
        description: 'Step by a larger increment',
      ),
    ],
  );

  String _builtInHelpExplanation() {
    final range = _describeRange(_minimum, _maximum);
    final track = component.trackWidth == null
        ? ''
        : ' Shown as a gauge ${component.trackWidth} cells wide.';
    return 'Steps a whole-number answer by ${component.step} with Arrow '
        'keys and by $_pageStep with PageUp/PageDown. The answer is always '
        'an integer$range.$track';
  }

  int? get _minimum =>
      component.minimum ?? (component.trackWidth == null ? null : 0);
  int? get _maximum =>
      component.maximum ?? (component.trackWidth == null ? null : 100);

  int get _base => _minimum ?? 0;
  int get _pageStep =>
      _pageStepOrDefault(component.step, component.pageStep).toInt();

  int _normalizeInitial() {
    final configured = component.initialValue;
    if (configured != null) {
      final minimum = _minimum;
      final maximum = _maximum;
      if ((minimum != null && configured < minimum) ||
          (maximum != null && configured > maximum) ||
          _snapInt(configured, component.step, _base) != configured) {
        throw ArgumentError.value(
          configured,
          'initialValue',
          'must be within bounds and aligned to step',
        );
      }
    }
    return configured ?? _minimum ?? 0;
  }

  int _clampInt(int value) => _clampNumber(value, _minimum, _maximum).toInt();

  void _setValue(int value) {
    final next = _clampInt(_snapInt(value, component.step, _base));
    if (next != _value) {
      setState(() => _value = next);
    }
  }

  bool _handleKey(KeyboardEvent event) {
    final target = _stepperTargetForKey(
      event,
      current: _value,
      step: component.step,
      pageStep: _pageStep,
      minimum: _minimum,
      maximum: _maximum,
      snap: (value) => _snapInt(value.round(), component.step, _base),
    );
    if (target == null) return false;
    _setValue(target.toInt());
    return true;
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final ascii = AsciiChrome.maybeOf(context);
    final valueText = '$_value';
    var text = ascii == null
        ? '< $valueText >'
        : _asciiStepperText(
            ascii,
            valueText: valueText,
            value: _value,
            minimum: _minimum,
            maximum: _maximum,
          );
    final trackWidth = component.trackWidth;
    final minimum = _minimum;
    final maximum = _maximum;
    if (trackWidth != null && minimum != null && maximum != null) {
      final track = ascii == null
          ? _track(
              minimum.toDouble(),
              maximum.toDouble(),
              _value.toDouble(),
              trackWidth,
            )
          : _skinnedTrack(
              ascii.skin,
              minimum.toDouble(),
              maximum.toDouble(),
              _value.toDouble(),
              trackWidth,
              includeKnob: _gaugeClusterOwns(
                ascii,
                AsciiComponentAnatomy.numericRangeControl,
              ),
            );
      text = '$track $valueText';
    }
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: _handleKey,
        child: _focusedNumericText(text, focused: isFocused, theme: theme),
      ),
    );
  }
}

/// A standalone, state-owning decimal control.
///
/// Its interaction and keyboard contract match [IntegerField], but the
/// answer is always a finite typed `double` and decimal steps are snapped with
/// decimal-aware rounding to avoid binary floating-point artifacts.
///
/// ### Basic usage
///
/// ```dart
/// const DecimalField(label: 'timeout seconds');
/// ```
///
/// ### Starting value (`initialValue`)
///
/// ```dart
/// const DecimalField(label: 'timeout seconds', initialValue: 2.5);
/// ```
///
/// ### Inclusive bounds (`minimum`, `maximum`)
///
/// ```dart
/// const DecimalField(
///   label: 'scale factor',
///   minimum: 0.5,
///   maximum: 4.0,
/// );
/// ```
///
/// ### Small and large increments (`step`, `pageStep`)
///
/// ```dart
/// const DecimalField(
///   label: 'opacity',
///   step: 0.1,
///   pageStep: 0.5,
/// );
/// ```
///
/// ### Visual track (`trackWidth`)
///
/// ```dart
/// const DecimalField(
///   label: 'opacity',
///   minimum: 0,
///   maximum: 1,
///   step: 0.1,
///   trackWidth: 16,
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const DecimalField(label: 'opacity', standaloneFocused: false);
/// ```
class DecimalField extends StatefulFormField {
  const DecimalField({
    super.key,
    required super.label,
    super.explanation,
    super.standaloneFocused,
    this.initialValue,
    this.minimum,
    this.maximum,
    this.step = 1,
    this.pageStep,
    this.trackWidth,
  }) : assert(step > 0, 'step must be positive'),
       assert(pageStep == null || pageStep > 0, 'pageStep must be positive'),
       assert(
         minimum == null || maximum == null || minimum <= maximum,
         'minimum must not exceed maximum',
       );

  /// Initial value seed; defaults to [minimum] when configured, otherwise 0.
  final double? initialValue;

  /// Optional inclusive lower bound.
  final double? minimum;

  /// Optional inclusive upper bound.
  final double? maximum;

  /// Small increment.
  final double step;

  /// Large increment; defaults to ten [step]s.
  final double? pageStep;

  /// Optional visual track width in terminal cells.
  final int? trackWidth;

  @override
  State<DecimalField> createState() => DecimalFieldState();
}

/// State for [DecimalField].
class DecimalFieldState extends FormFieldState<DecimalField> {
  late double _value = _normalizeInitial();

  /// The current typed decimal answer.
  double get value => _value;

  /// Canonical compact display of [value].
  String get displayText => _formatDouble(_value);

  @override
  Object? readValue() => _value;

  @override
  String get controlKind => 'decimal control';

  @override
  FormFieldHelp get fieldHelp => composeFieldHelp(
    explanation: _builtInHelpExplanation(),
    applicationExplanation: component.explanation,
    keys: const [
      FormKeyHelp(key: 'Arrow keys', description: 'Step the value'),
      FormKeyHelp(
        key: 'PageUp/PageDown',
        description: 'Step by a larger increment',
      ),
    ],
  );

  String _builtInHelpExplanation() {
    final range = _describeRange(_minimum, _maximum);
    final track = component.trackWidth == null
        ? ''
        : ' Shown as a gauge ${component.trackWidth} cells wide.';
    return 'Steps a decimal answer by ${component.step} with Arrow keys and '
        'by $_pageStep with PageUp/PageDown. The answer is always a number '
        'on that step$range.$track';
  }

  double? get _minimum =>
      component.minimum ?? (component.trackWidth == null ? null : 0);
  double? get _maximum =>
      component.maximum ?? (component.trackWidth == null ? null : 100);

  double get _base => _minimum ?? 0;
  double get _pageStep =>
      _pageStepOrDefault(component.step, component.pageStep).toDouble();

  double _normalizeInitial() {
    final configured = component.initialValue;
    if (configured != null) {
      final minimum = _minimum;
      final maximum = _maximum;
      final snapped = _snapDouble(configured, component.step, _base);
      if ((minimum != null && configured < minimum) ||
          (maximum != null && configured > maximum) ||
          (snapped - configured).abs() > 0.000000001) {
        throw ArgumentError.value(
          configured,
          'initialValue',
          'must be within bounds and aligned to step',
        );
      }
    }
    return configured ?? _minimum ?? 0.0;
  }

  double _clampDouble(double value) =>
      _clampNumber(value, _minimum, _maximum).toDouble();

  void _setValue(double value) {
    final next = _clampDouble(_snapDouble(value, component.step, _base));
    if (next != _value) {
      setState(() => _value = next);
    }
  }

  bool _handleKey(KeyboardEvent event) {
    final target = _stepperTargetForKey(
      event,
      current: _value,
      step: component.step,
      pageStep: _pageStep,
      minimum: _minimum,
      maximum: _maximum,
      snap: (value) => _snapDouble(value.toDouble(), component.step, _base),
    );
    if (target == null) return false;
    _setValue(target.toDouble());
    return true;
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final ascii = AsciiChrome.maybeOf(context);
    var text = ascii == null
        ? '< $displayText >'
        : _asciiStepperText(
            ascii,
            valueText: displayText,
            value: _value,
            minimum: _minimum,
            maximum: _maximum,
          );
    final trackWidth = component.trackWidth;
    final minimum = _minimum;
    final maximum = _maximum;
    if (trackWidth != null && minimum != null && maximum != null) {
      final track = ascii == null
          ? _track(minimum, maximum, _value, trackWidth)
          : _skinnedTrack(
              ascii.skin,
              minimum,
              maximum,
              _value,
              trackWidth,
              includeKnob: _gaugeClusterOwns(
                ascii,
                AsciiComponentAnatomy.numericRangeControl,
              ),
            );
      text = '$track $displayText';
    }
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: _handleKey,
        child: _focusedNumericText(text, focused: isFocused, theme: theme),
      ),
    );
  }
}

num _pageStepOrDefault(num step, num? pageStep) => pageStep ?? step * 10;

num? _stepperTargetForKey(
  KeyboardEvent event, {
  required num current,
  required num step,
  required num pageStep,
  required num? minimum,
  required num? maximum,
  required num Function(num value) snap,
}) {
  num? direction;
  var amount = step;
  if (event.logicalKey == LogicalKey.arrowUp ||
      event.logicalKey == LogicalKey.arrowRight) {
    direction = 1;
  } else if (event.logicalKey == LogicalKey.arrowDown ||
      event.logicalKey == LogicalKey.arrowLeft) {
    direction = -1;
  } else if (event.logicalKey == LogicalKey.pageUp) {
    direction = 1;
    amount = pageStep;
  } else if (event.logicalKey == LogicalKey.pageDown) {
    direction = -1;
    amount = pageStep;
  } else if (event.logicalKey == LogicalKey.home && minimum != null) {
    return minimum;
  } else if (event.logicalKey == LogicalKey.end && maximum != null) {
    return maximum;
  }
  if (direction == null) return null;
  return snap(current) + direction * amount;
}

Text _focusedNumericText(
  String text, {
  required bool focused,
  required TuiThemeData theme,
}) {
  return Text(
    text,
    style: TextStyle(
      color: focused ? theme.primary : theme.onSurface,
      fontWeight: focused ? FontWeight.bold : FontWeight.normal,
    ),
  );
}

int _snapInt(int value, int step, int base) {
  final units = ((value - base) / step).round();
  return base + units * step;
}

num _clampNumber(num value, num? minimum, num? maximum) {
  var result = value;
  if (minimum != null && result < minimum) result = minimum;
  if (maximum != null && result > maximum) result = maximum;
  return result;
}

double _snapDouble(double value, double step, double base) {
  final units = ((value - base) / step).round();
  final snapped = base + units * step;
  return _roundForStep(snapped, step);
}

double _roundForStep(double value, double step) {
  final places = math.min(12, _decimalPlaces(step) + 2);
  final factor = math.pow(10, places).toDouble();
  return (value * factor).roundToDouble() / factor;
}

int _decimalPlaces(double value) {
  final text = value.toString();
  final exponentIndex = text.indexOf('e');
  if (exponentIndex < 0) {
    final dot = text.indexOf('.');
    return dot < 0 ? 0 : text.length - dot - 1;
  }
  final mantissa = text.substring(0, exponentIndex);
  final exponent = int.parse(text.substring(exponentIndex + 1));
  final dot = mantissa.indexOf('.');
  final mantissaPlaces = dot < 0 ? 0 : mantissa.length - dot - 1;
  return math.max(0, mantissaPlaces - exponent);
}

String _formatDouble(double value) {
  final rounded = _roundForStep(value, 0.000000000001);
  return rounded.toString();
}

bool _gaugeClusterOwns(AsciiChrome ascii, AsciiComponentAnatomy anatomy) {
  return ascii.treatmentOwning(anatomy) == AsciiComponentTreatment.gaugeCluster;
}

String _asciiStepperText(
  AsciiChrome ascii, {
  required String valueText,
  required num value,
  required num? minimum,
  required num? maximum,
}) {
  final skin = ascii.skin;
  final gaugeCluster = _gaugeClusterOwns(
    ascii,
    AsciiComponentAnatomy.numericStepperControl,
  );
  var gauge = '';
  if (gaugeCluster && minimum != null && maximum != null) {
    final track = _skinnedTrack(
      skin,
      minimum.toDouble(),
      maximum.toDouble(),
      value.toDouble(),
      10,
      includeKnob: false,
    );
    gauge = '$track ';
  }
  return '${skin.stepperDecrement} $gauge$valueText '
      '${skin.stepperIncrement}';
}

String _skinnedTrack(
  AsciiSkin skin,
  double minimum,
  double maximum,
  double value,
  int cells, {
  required bool includeKnob,
}) {
  final span = maximum - minimum;
  final ratio = span == 0
      ? 0.0
      : ((value - minimum) / span).clamp(0.0, 1.0).toDouble();

  final knobPosition = includeKnob
      ? (ratio * (cells - 1)).round().clamp(0, cells - 1).toInt()
      : null;
  final filledCells =
      knobPosition ?? (ratio * cells).round().clamp(0, cells).toInt();
  final body = List<String>.generate(cells, (index) {
    if (index == knobPosition) return skin.rangeKnob;
    return index < filledCells ? skin.rangeFill : skin.rangeEmpty;
  });

  // Optional scale ticks are fixed fractional scale positions measured with
  // the same value-to-cell mapping as the knob. They mark the scale ahead of
  // the measured region: fill and the knob always win over a tick, so a tick
  // can never be mistaken for value position.
  final tick = skin.rangeScaleTick;
  if (tick != null && cells > 1) {
    for (final fraction in const [0.25, 0.5, 0.75]) {
      final position = (fraction * (cells - 1)).round();
      if (position < 0 || position >= cells) continue;
      if (position == knobPosition) continue;
      if (position < filledCells) continue;
      body[position] = tick;
    }
  }

  return '${skin.rangeStart}${body.join()}${skin.rangeEnd}';
}

String _track(double minimum, double maximum, double value, int cells) {
  final span = maximum - minimum;
  final ratio = span == 0 ? 0.0 : (value - minimum) / span;
  final position = (ratio * (cells - 1)).round().clamp(0, cells - 1);
  return '[${List.generate(cells, (i) => i == position ? '#' : '-').join()}]';
}

String _describeRange(num? minimum, num? maximum) {
  if (minimum != null && maximum != null) {
    return '; the allowed range is $minimum to $maximum';
  }
  if (minimum != null) return '; the minimum is $minimum';
  if (maximum != null) return '; the maximum is $maximum';
  return '';
}
