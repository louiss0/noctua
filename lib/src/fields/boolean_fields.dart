import 'package:nocterm/nocterm.dart';

import '../ascii/ascii_chrome.dart';
import '../ascii/ascii_treatments.dart';
import '../core/field_shell.dart';
import '../core/form_controller.dart';
import '../core/form_field.dart';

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
  FormFieldHelp get fieldHelp => composeFieldHelp(
    explanation:
        'A strict boolean answer that is always true or false. The answer '
        'starts as ${_toggle.value ? 'true' : 'false'} and toggles between '
        'true and false; false is a real answer, not a missing value, and '
        'there is no unanswered or reset key.',
    applicationExplanation: component.explanation,
    keys: const [
      FormKeyHelp(key: 'Enter/Space', description: 'toggle the answer'),
    ],
  );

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
    final owner = ascii.treatmentOwning(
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
    super.explanation,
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
    super.explanation,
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

/// Source identifiers for the default confirmation words.
///
/// The enum names are the default words used by [ConfirmField]; they are not
/// the field's submitted answer type. Applications can replace those lowercase
/// defaults with custom words through the field's affirmativeWord and
/// negativeWord parameters.
enum YesNo {
  /// The affirmative confirmation choice.
  yes,

  /// The negative confirmation choice.
  no,
}

/// A nullable two-word confirmation field.
///
/// The answer is null until one of the two configured words is explicitly
/// activated. Left and Right move the highlight without answering, Enter or
/// Space activates the highlighted word, either word's distinct first letter
/// answers directly, and Ctrl+U clears the answer. The emitted answer is the
/// exact configured word, never a boolean.
///
/// ### Basic usage
///
/// ```dart
/// ConfirmField(label: 'send invitation email');
/// ```
///
/// ### Pre-selected answer (`initialValue`)
///
/// The seed must exactly match one of the configured words:
///
/// ```dart
/// ConfirmField(label: 'send invitation email', initialValue: 'yes');
/// ```
///
/// ### Custom emitted words (`affirmativeWord`, `negativeWord`)
///
/// The two visible choices are also the exact values emitted in a submission
/// map. By default they are the `.name` values of [YesNo.yes] and [YesNo.no]:
///
/// ```dart
/// ConfirmField(
///   label: 'deployment mode',
///   affirmativeWord: 'Approve',
///   negativeWord: 'Reject',
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// ConfirmField(label: 'confirm', standaloneFocused: false);
/// ```
class ConfirmField extends StatefulFormField {
  ConfirmField({
    super.key,
    required super.label,
    this.initialValue,
    String? affirmativeWord,
    String? negativeWord,
    super.explanation,
    super.standaloneFocused,
  }) : affirmativeWord = affirmativeWord ?? YesNo.yes.name,
       negativeWord = negativeWord ?? YesNo.no.name {
    _checkConfirmWord(this.affirmativeWord, 'affirmativeWord');
    _checkConfirmWord(this.negativeWord, 'negativeWord');
    if (this.affirmativeWord == this.negativeWord) {
      throw ArgumentError.value(
        this.negativeWord,
        'negativeWord',
        'affirmativeWord and negativeWord must be distinct',
      );
    }
    if (initialValue != null &&
        initialValue != this.affirmativeWord &&
        initialValue != this.negativeWord) {
      throw ArgumentError.value(
        initialValue,
        'initialValue',
        'must exactly match one of the configured words',
      );
    }
  }

  /// The initial nullable word answer seed.
  final String? initialValue;

  /// The visible affirmative word and exact affirmative emitted answer.
  final String affirmativeWord;

  /// The visible negative word and exact negative emitted answer.
  final String negativeWord;

  @override
  State<ConfirmField> createState() => ConfirmFieldState();
}

void _checkConfirmWord(String word, String parameterName) {
  if (word.trim().isEmpty) {
    throw ArgumentError.value(word, parameterName, 'must not be blank');
  }
  if (word.trim() != word) {
    throw ArgumentError.value(
      word,
      parameterName,
      'must not contain leading or trailing whitespace',
    );
  }
}

/// Public state for [ConfirmField].
class ConfirmFieldState extends FormFieldState<ConfirmField> {
  late String? _value = component.initialValue;
  late int _highlightedIndex = component.initialValue == component.negativeWord
      ? 1
      : 0;

  /// The current nullable emitted word.
  String? get value => _value;

  /// Zero when the affirmative word is highlighted, one when the negative
  /// word is highlighted.
  int get highlightedIndex => _highlightedIndex;

  @override
  String? readValue() => _value;

  @override
  String get controlKind => 'confirm';

  bool get _firstLettersDistinct =>
      _firstRuneText(component.affirmativeWord).toLowerCase() !=
      _firstRuneText(component.negativeWord).toLowerCase();

  @override
  FormFieldHelp get fieldHelp => composeFieldHelp(
    explanation:
        'A confirmation answer whose affirmative answer is the exact word '
        '"${component.affirmativeWord}" and whose negative answer is the '
        'exact word "${component.negativeWord}". Until one is chosen the '
        'answer is unanswered (null), which is distinct from either explicit '
        'answer; Ctrl+U returns it to unanswered.',
    applicationExplanation: component.explanation,
    keys: [
      const FormKeyHelp(key: 'Left/Right', description: 'move the highlight'),
      const FormKeyHelp(
        key: 'Enter/Space',
        description: 'choose the highlighted word',
      ),
      if (_firstLettersDistinct)
        const FormKeyHelp(
          key: 'Distinct first letters',
          description: 'answer with a word directly',
        ),
      const FormKeyHelp(key: 'Ctrl+U', description: 'clear the answer'),
    ],
  );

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

    final directWord = _directWord(_typedCharacter(event));
    if (directWord != null) {
      setState(() {
        _value = directWord;
        _highlightedIndex = directWord == component.affirmativeWord ? 0 : 1;
      });
      return true;
    }

    if (event.logicalKey == LogicalKey.enter ||
        event.logicalKey == LogicalKey.space) {
      setState(
        () => _value = _highlightedIndex == 0
            ? component.affirmativeWord
            : component.negativeWord,
      );
      return true;
    }
    if (event.matches(LogicalKey.keyU, ctrl: true)) {
      setState(() => _value = null);
      return true;
    }
    return false;
  }

  String? _typedCharacter(KeyboardEvent event) {
    if (event.isControlPressed || event.isAltPressed || event.isMetaPressed) {
      return null;
    }
    final character = event.character;
    if (character != null && character.isNotEmpty) {
      return character;
    }
    final keyId = event.logicalKey.keyId;
    if (keyId >= 0x61 && keyId <= 0x7a) {
      return String.fromCharCode(keyId);
    }
    return null;
  }

  String? _directWord(String? character) {
    if (character == null || character.isEmpty) {
      return null;
    }
    final affirmativeInitial = _firstRuneText(component.affirmativeWord);
    final negativeInitial = _firstRuneText(component.negativeWord);
    if (affirmativeInitial.toLowerCase() == negativeInitial.toLowerCase()) {
      return null;
    }
    final typed = character.toLowerCase();
    if (typed == affirmativeInitial.toLowerCase()) {
      return component.affirmativeWord;
    }
    if (typed == negativeInitial.toLowerCase()) {
      return component.negativeWord;
    }
    return null;
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final ascii = AsciiChrome.maybeOf(context);
    final confirmOwner = ascii?.treatmentOwning(
      AsciiComponentAnatomy.confirmControl,
    );
    final cockpit = confirmOwner == AsciiComponentTreatment.cockpitChecklist;
    final radioDial = confirmOwner == AsciiComponentTreatment.radioDial;

    String choiceText(int index, String word) {
      final highlighted = isFocused && _highlightedIndex == index;
      final selected = _value == word;
      if (ascii == null) {
        return ' ${highlighted ? '>' : ' '}${selected ? '●' : '○'} $word ';
      }

      final skin = ascii.skin;
      if (cockpit) {
        final checklistMarker = selected
            ? skin.checkboxChecked
            : skin.checkboxUnchecked;
        final status = selected ? '[ON]' : '[off]';
        return ' ${highlighted ? skin.focusMarker : ' '}'
            '$checklistMarker $word $status ';
      }

      final radioMarker = selected ? skin.radioSelected : skin.radioUnselected;
      if (radioDial) {
        // Radio Dial uses the tuner rule below as its position affordance, so
        // the option row itself remains a clean sequence of radio markers.
        return ' $radioMarker $word ';
      }
      return ' ${highlighted ? skin.focusMarker : ' '}'
          '$radioMarker $word ';
    }

    final affirmativeText = choiceText(0, component.affirmativeWord);
    final negativeText = choiceText(1, component.negativeWord);

    Component choice(int index, String text, String word) {
      final highlighted = isFocused && _highlightedIndex == index;
      final selected = _value == word;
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
        choice(0, affirmativeText, component.affirmativeWord),
        SizedBox(width: gap.toDouble()),
        choice(1, negativeText, component.negativeWord),
      ],
    );

    Component choices = choicesRow;
    if (radioDial) {
      // The caret is treatment-owned ASCII chrome: it marks the currently
      // highlighted tuning position independently of whether either side has
      // been selected. That distinction preserves the nullable answer state.
      final affirmativeWidth = affirmativeText.length;
      final negativeWidth = negativeText.length;
      final tunerColumn = _highlightedIndex == 0
          ? affirmativeWidth ~/ 2
          : affirmativeWidth + gap + (negativeWidth ~/ 2);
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

String _firstRuneText(String value) => String.fromCharCode(value.runes.first);
