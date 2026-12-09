import 'package:nocterm/nocterm.dart';

import '../ascii/ascii_chrome.dart';
import '../ascii/ascii_theme_profile.dart';
import '../ascii/ascii_treatments.dart';
import '../core/field_shell.dart';
import '../core/form_controller.dart';
import '../core/form_field.dart';

/// Finds the treatment contract that owns [anatomy] in [profile].
///
/// Ownership is surface-granular. In particular, Checkbox Matrix owns only
/// multi-select arrangement; this file consults the standalone boolean and
/// yes/no surfaces owned by Cockpit Checklist and Radio Dial.
AsciiComponentTreatment? _treatmentOwning(
  AsciiThemeProfile profile,
  AsciiComponentAnatomy anatomy,
) {
  for (final treatment in profile.componentTreatments) {
    if (treatment.ownedAnatomies.contains(anatomy)) {
      return treatment;
    }
  }
  return null;
}

/// Applies ASCII control chrome without touching the interactive child.
///
/// Compatibility mode returns [child] unchanged. In ASCII mode the frame is
/// visual chrome around the same [Focusable] subtree, so keys, answer state,
/// focus ownership, and hit-testing within the control are unchanged.
Component _booleanControlFrame(
  AsciiChrome? ascii, {
  required bool focused,
  required Component child,
}) {
  if (ascii == null) {
    return child;
  }
  return ascii.controlFrame(
    focused: focused,
    padding: const EdgeInsets.symmetric(horizontal: 1),
    child: child,
  );
}

/// Shared strict-boolean toggle state, activation, and focus presentation.
abstract class _StrictBooleanFieldState<C extends StatefulFormField>
    extends FormFieldState<C> {
  late final _StrictBooleanToggle _toggle = _StrictBooleanToggle(initialValue);

  bool get initialValue;
  String get truePresentation;
  String get falsePresentation;
  String get trueStateText;
  String get falseStateText;

  /// The current strict boolean answer.
  bool get value => _toggle.value;

  @override
  bool readValue() => _toggle.value;

  @override
  String get controlKind => component is SwitchField ? 'switch' : 'checkbox';

  @override
  List<FormKeyHelp> get keyHelp => const [
    FormKeyHelp(key: 'Enter/Space', description: 'toggle the answer'),
  ];

  bool handleToggleKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.enter ||
        event.logicalKey == LogicalKey.space) {
      setState(_toggle.toggle);
      return true;
    }
    return false;
  }

  String _presentation(AsciiChrome? ascii) {
    final value = _toggle.value;
    if (ascii == null) {
      return value ? truePresentation : falsePresentation;
    }

    final stateText = value ? trueStateText : falseStateText;
    final checklistMarker = value
        ? ascii.skin.checkboxChecked
        : ascii.skin.checkboxUnchecked;
    final owner = _treatmentOwning(
      ascii.profile,
      AsciiComponentAnatomy.standaloneBooleanState,
    );
    if (owner == AsciiComponentTreatment.cockpitChecklist) {
      // Cockpit Checklist deliberately combines a checklist mark with an
      // on/off status readout. The control-specific state word remains in
      // the middle so a checkbox still reads as checked/unchecked and a
      // switch still reads as enabled/disabled.
      return '$checklistMarker $stateText ${value ? '[ON]' : '[off]'}';
    }

    if (component is CheckboxField) {
      return '$checklistMarker $stateText';
    }
    return value ? truePresentation : falsePresentation;
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final ascii = AsciiChrome.maybeOf(context);
    final control = Focusable(
      focused: isFocused,
      onKeyEvent: handleToggleKey,
      child: Text(
        _presentation(ascii),
        style: TextStyle(
          color: isFocused ? theme.primary : theme.onSurface,
          fontWeight: isFocused ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: _booleanControlFrame(ascii, focused: isFocused, child: control),
    );
  }
}

final class _StrictBooleanToggle {
  _StrictBooleanToggle(this.value);

  bool value;

  void toggle() {
    value = !value;
  }
}

/// A standalone strict-boolean checkbox field.
///
/// Checkbox answers are always true or false and default to false. Enter or
/// Space toggles the answer. False is a real answer, not a missing value.
///
/// ### Basic usage
///
/// ```dart
/// const CheckboxField(label: 'initialize git repository');
/// ```
///
/// ### Starting checked (`initialValue`)
///
/// ```dart
/// const CheckboxField(
///   label: 'initialize git repository',
///   initialValue: true,
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const CheckboxField(
///   label: 'accept terms',
///   standaloneFocused: false,
/// );
/// ```
class CheckboxField extends StatefulFormField {
  const CheckboxField({
    super.key,
    required super.label,
    this.initialValue = false,
    super.standaloneFocused,
  });

  /// The initial boolean answer seed.
  final bool initialValue;

  @override
  State<CheckboxField> createState() => CheckboxFieldState();
}

/// Public state for [CheckboxField].
class CheckboxFieldState extends _StrictBooleanFieldState<CheckboxField> {
  @override
  bool get initialValue => component.initialValue;

  @override
  String get truePresentation => '[x] checked';

  @override
  String get falsePresentation => '[ ] unchecked';

  @override
  String get trueStateText => 'checked';

  @override
  String get falseStateText => 'unchecked';
}

/// A strict-boolean switch field.
///
/// Switch answers are always true or false and default to false. Enter or
/// Space toggles the answer.
///
/// ### Basic usage
///
/// ```dart
/// const SwitchField(label: 'dry run');
/// ```
///
/// ### Starting enabled (`initialValue`)
///
/// ```dart
/// const SwitchField(label: 'dry run', initialValue: true);
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const SwitchField(label: 'dry run', standaloneFocused: false);
/// ```
class SwitchField extends StatefulFormField {
  const SwitchField({
    super.key,
    required super.label,
    this.initialValue = false,
    super.standaloneFocused,
  });

  /// The initial boolean answer seed.
  final bool initialValue;

  @override
  State<SwitchField> createState() => SwitchFieldState();
}

/// Public state for [SwitchField].
class SwitchFieldState extends _StrictBooleanFieldState<SwitchField> {
  @override
  bool get initialValue => component.initialValue;

  @override
  String get truePresentation => '[on ] enabled';

  @override
  String get falsePresentation => '[off] disabled';

  @override
  String get trueStateText => 'enabled';

  @override
  String get falseStateText => 'disabled';
}

/// A nullable yes/no answer field.
///
/// The answer is null until Yes or No is explicitly activated. Left and
/// Right move the highlight without answering, Enter or Space activates the
/// highlighted side, Y and N answer directly, and Ctrl+U clears the answer.
///
/// ### Basic usage
///
/// ```dart
/// const YesNoField(label: 'send invitation email');
/// ```
///
/// ### Pre-selected answer (`initialValue`)
///
/// ```dart
/// const YesNoField(label: 'send invitation email', initialValue: true);
/// ```
///
/// ### Custom affirmative and negative labels (`yesLabel`, `noLabel`)
///
/// [yesLabel] and [noLabel] customize the two visible choices together
/// (defaults `'Yes'` and `'No'`):
///
/// ```dart
/// const YesNoField(
///   label: 'deployment mode',
///   yesLabel: 'Approve',
///   noLabel: 'Reject',
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const YesNoField(label: 'confirm', standaloneFocused: false);
/// ```
class YesNoField extends StatefulFormField {
  const YesNoField({
    super.key,
    required super.label,
    this.initialValue,
    this.yesLabel = 'Yes',
    this.noLabel = 'No',
    super.standaloneFocused,
  });

  /// The initial nullable boolean answer seed.
  final bool? initialValue;

  /// The visible affirmative label.
  final String yesLabel;

  /// The visible negative label.
  final String noLabel;

  @override
  State<YesNoField> createState() => YesNoFieldState();
}

/// Public state for [YesNoField].
class YesNoFieldState extends FormFieldState<YesNoField> {
  late bool? _value = component.initialValue;
  late int _highlightedIndex = switch (component.initialValue) {
    true => 0,
    false => 1,
    null => 0,
  };

  /// The current nullable boolean answer.
  bool? get value => _value;

  /// Zero when Yes is highlighted, one when No is highlighted.
  int get highlightedIndex => _highlightedIndex;

  @override
  bool? readValue() => _value;

  @override
  String get controlKind => 'yes/no choice';

  @override
  List<FormKeyHelp> get keyHelp => const [
    FormKeyHelp(key: 'Left/Right', description: 'move the highlight'),
    FormKeyHelp(
      key: 'Enter/Space',
      description: 'choose the highlighted answer',
    ),
    FormKeyHelp(key: 'Y/N', description: 'answer yes or no directly'),
    FormKeyHelp(key: 'Ctrl+U', description: 'clear the answer'),
  ];

  bool _handleKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.arrowLeft ||
        event.logicalKey == LogicalKey.arrowRight) {
      setState(
        () => _highlightedIndex = event.logicalKey == LogicalKey.arrowLeft
            ? 0
            : 1,
      );
      return true;
    }
    if (event.logicalKey == LogicalKey.keyY) {
      setState(() => _value = true);
      return true;
    }
    if (event.logicalKey == LogicalKey.keyN) {
      setState(() => _value = false);
      return true;
    }
    if (event.logicalKey == LogicalKey.enter ||
        event.logicalKey == LogicalKey.space) {
      setState(() => _value = _highlightedIndex == 0);
      return true;
    }
    if (event.matches(LogicalKey.keyU, ctrl: true)) {
      setState(() => _value = null);
      return true;
    }
    return false;
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final ascii = AsciiChrome.maybeOf(context);
    final yesNoOwner = ascii == null
        ? null
        : _treatmentOwning(ascii.profile, AsciiComponentAnatomy.yesNoControl);
    final cockpit = yesNoOwner == AsciiComponentTreatment.cockpitChecklist;
    final radioDial = yesNoOwner == AsciiComponentTreatment.radioDial;

    String choiceText(int index, String label, bool answer) {
      final highlighted = isFocused && _highlightedIndex == index;
      final selected = _value == answer;
      if (ascii == null) {
        return ' ${highlighted ? '>' : ' '}${selected ? '●' : '○'} $label ';
      }

      final skin = ascii.skin;
      if (cockpit) {
        final checklistMarker = selected
            ? skin.checkboxChecked
            : skin.checkboxUnchecked;
        final status = selected ? '[ON]' : '[off]';
        return ' ${highlighted ? skin.focusMarker : ' '}'
            '$checklistMarker $label $status ';
      }

      final radioMarker = selected ? skin.radioSelected : skin.radioUnselected;
      if (radioDial) {
        // Radio Dial uses the tuner rule below as its position affordance, so
        // the option row itself remains a clean sequence of radio markers.
        return ' $radioMarker $label ';
      }
      return ' ${highlighted ? skin.focusMarker : ' '}'
          '$radioMarker $label ';
    }

    final yesText = choiceText(0, component.yesLabel, true);
    final noText = choiceText(1, component.noLabel, false);

    Component choice(int index, String text, bool answer) {
      final highlighted = isFocused && _highlightedIndex == index;
      final selected = _value == answer;
      return Text(
        text,
        style: TextStyle(
          color: highlighted ? theme.onPrimary : theme.onSurface,
          backgroundColor: highlighted ? theme.primary : null,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
      );
    }

    final gap = radioDial ? 4 : 1;
    final choicesRow = Row(
      children: [
        choice(0, yesText, true),
        SizedBox(width: gap.toDouble()),
        choice(1, noText, false),
      ],
    );

    Component choices = choicesRow;
    if (radioDial) {
      // The caret is treatment-owned ASCII chrome: it marks the currently
      // highlighted tuning position independently of whether either side has
      // been selected. That distinction preserves the nullable answer state.
      final yesWidth = yesText.length;
      final noWidth = noText.length;
      final tunerColumn = _highlightedIndex == 0
          ? yesWidth ~/ 2
          : yesWidth + gap + (noWidth ~/ 2);
      choices = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          choicesRow,
          Text(
            '${''.padLeft(tunerColumn)}^',
            style: TextStyle(
              color: isFocused ? theme.primary : theme.outline,
              fontWeight: isFocused ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      );
    }

    final control = Focusable(
      focused: isFocused,
      onKeyEvent: _handleKey,
      child: choices,
    );
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: _booleanControlFrame(ascii, focused: isFocused, child: control),
    );
  }
}
