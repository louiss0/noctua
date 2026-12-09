import 'package:nocterm/nocterm.dart';

import '../ascii/ascii_chrome.dart';
import '../ascii/ascii_rule_renderer.dart';
import '../ascii/ascii_treatments.dart';
import '../core/field_shell.dart';
import '../core/form_controller.dart';
import '../core/form_field.dart';

/// A typed option in a choice field.
///
/// The [value] is the answer contributed to form emissions. [label] is the
/// visible text for that value; [description] is optional explanatory text.
/// Disabled options remain visible but are skipped by keyboard movement and
/// cannot be selected. [initiallySelected] seeds a control when no explicit
/// initial value is supplied.
///
/// ### Basic usage
///
/// ```dart
/// const ChoiceOption(value: 'mit', label: 'MIT');
/// ```
///
/// ### Explanatory text (`description`)
///
/// ```dart
/// const ChoiceOption(
///   value: 'canary',
///   label: 'Canary',
///   description: 'Roll out to 5% of traffic first',
/// );
/// ```
///
/// ### Disabled option (`disabled`)
///
/// ```dart
/// const ChoiceOption(
///   value: 'legacy',
///   label: 'Legacy',
///   disabled: true,
/// );
/// ```
///
/// ### Seeding from the option itself (`initiallySelected`)
///
/// Used when the enclosing choice field does not pass an explicit
/// `initialValue` / `initialValues`:
///
/// ```dart
/// const ChoiceOption(
///   value: 'staging',
///   label: 'Staging',
///   initiallySelected: true,
/// );
/// ```
class ChoiceOption<T> {
  const ChoiceOption({
    required this.value,
    required this.label,
    this.description,
    this.disabled = false,
    this.initiallySelected = false,
  });

  /// The typed answer value represented by this option.
  final T value;

  /// The visible option label.
  final String label;

  /// Optional explanatory text rendered with the label.
  final String? description;

  /// Whether this option is visible but unavailable for selection.
  final bool disabled;

  /// Whether this option seeds the control's initial answer.
  final bool initiallySelected;
}

/// Shared highlight and committed-value state for single-choice controls.
final class _SingleChoiceSelection<T> {
  factory _SingleChoiceSelection(
    List<ChoiceOption<T>> options,
    T? explicitInitialValue,
  ) {
    final value = explicitInitialValue ?? _initiallySelectedValue(options);
    return _SingleChoiceSelection._(value, _initialHighlight(options, value));
  }

  _SingleChoiceSelection._(this.value, this.highlightedIndex);

  T? value;
  int highlightedIndex;

  void move(List<ChoiceOption<T>> options, int delta) {
    highlightedIndex = _nextEnabledIndex(options, highlightedIndex, delta);
  }

  void resetHighlight(List<ChoiceOption<T>> options) {
    highlightedIndex = _initialHighlight(options, value);
  }

  bool activateHighlighted(List<ChoiceOption<T>> options) {
    if (highlightedIndex < 0 || options[highlightedIndex].disabled) {
      return false;
    }
    value = options[highlightedIndex].value;
    return true;
  }

  void clear() {
    value = null;
  }
}

/// A single-choice radio list.
///
/// The answer is `null` until the user explicitly commits an enabled option
/// or the control is seeded. Arrow keys move the highlight without changing
/// the answer, Enter or Space commits the highlighted option, and Ctrl+U
/// clears the answer. The control takes one form focus stop.
///
/// ### Basic usage
///
/// ```dart
/// RadioList<String>(
///   label: 'environment',
///   options: const [
///     ChoiceOption(value: 'dev', label: 'Development'),
///     ChoiceOption(value: 'prod', label: 'Production'),
///   ],
/// );
/// ```
///
/// ### Pre-selected answer (`initialValue`)
///
/// ```dart
/// RadioList<String>(
///   label: 'environment',
///   initialValue: 'dev',
///   options: const [
///     ChoiceOption(value: 'dev', label: 'Development'),
///     ChoiceOption(value: 'prod', label: 'Production'),
///   ],
/// );
/// ```
///
/// ### Horizontal layout (`horizontal`)
///
/// Renders options in a single row and switches highlight movement to
/// Left/Right arrows:
///
/// ```dart
/// RadioList<String>(
///   label: 'role',
///   horizontal: true,
///   options: const [
///     ChoiceOption(value: 'member', label: 'Member'),
///     ChoiceOption(value: 'admin', label: 'Admin'),
///   ],
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// RadioList<String>(
///   label: 'role',
///   standaloneFocused: false,
///   options: const [
///     ChoiceOption(value: 'member', label: 'Member'),
///     ChoiceOption(value: 'admin', label: 'Admin'),
///   ],
/// );
/// ```
class RadioList<T> extends StatefulFormField {
  RadioList({
    super.key,
    required super.label,
    required List<ChoiceOption<T>> options,
    this.initialValue,
    this.horizontal = false,
    super.standaloneFocused,
  }) : options = _checkedOptions(options);

  /// The immutable configured options.
  final List<ChoiceOption<T>> options;

  /// The initial typed answer seed. Later edits are owned by the component.
  final T? initialValue;

  /// Whether options are laid out horizontally and use Left/Right movement.
  final bool horizontal;

  @override
  State<RadioList<T>> createState() => RadioListState<T>();
}

/// Public state for [RadioList], exposing its current typed answer.
class RadioListState<T> extends FormFieldState<RadioList<T>> {
  late final _selection = _SingleChoiceSelection<T>(
    component.options,
    component.initialValue,
  );

  /// The current typed answer, or null when unanswered.
  T? get value => _selection.value;

  /// The currently highlighted option index.
  int get highlightedIndex => _selection.highlightedIndex;

  @override
  T? readValue() => _selection.value;

  @override
  String get controlKind => 'radio list';

  @override
  List<FormKeyHelp> get keyHelp => const [
    FormKeyHelp(key: 'Arrow keys', description: 'Move the option highlight'),
    FormKeyHelp(
      key: 'Enter/Space',
      description: 'Select the highlighted option',
    ),
    FormKeyHelp(key: 'Ctrl+U', description: 'Clear the answer'),
  ];

  @override
  String? formatValue(Object? value) {
    if (value is T) return _labelFor(component.options, value);
    return null;
  }

  bool _handleKey(KeyboardEvent event) {
    final delta = _movementDelta(event, horizontal: component.horizontal);
    if (delta != null) {
      setState(() => _selection.move(component.options, delta));
      return true;
    }
    if (_isActivation(event)) {
      setState(() => _selection.activateHighlighted(component.options));
      return true;
    }
    if (_isClear(event)) {
      setState(_selection.clear);
      return true;
    }
    return false;
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final ascii = AsciiChrome.maybeOf(context);
    final descriptionSeparator = AsciiChrome.generatedText(
      context,
      compatibility: ' — ',
      ascii: ' - ',
    );
    final selectedMarker = ascii == null ? '(•)' : ascii.skin.radioSelected;
    final unselectedMarker = ascii == null ? '( )' : ascii.skin.radioUnselected;
    final focusMarker = AsciiChrome.focusMarker(context);
    final optionTexts = <String>[
      for (var i = 0; i < component.options.length; i++)
        '${_selection.value == component.options[i].value ? selectedMarker : unselectedMarker} '
            '${_optionText(component.options[i], descriptionSeparator: descriptionSeparator)}',
    ];
    final children = <Component>[
      for (var i = 0; i < component.options.length; i++)
        _optionLine(
          theme,
          isFocused && i == _selection.highlightedIndex,
          optionTexts[i],
          disabled: component.options[i].disabled,
          focusMarker: focusMarker,
        ),
    ];
    final useRadioDial =
        component.horizontal &&
        ascii != null &&
        ascii.ownsAnatomy(AsciiComponentAnatomy.horizontalRadioOptions) &&
        _selection.highlightedIndex >= 0;
    final Component control;
    if (useRadioDial) {
      var tunerOffset = 0;
      for (var i = 0; i < _selection.highlightedIndex; i++) {
        tunerOffset += optionTexts[i].length + 3;
      }
      tunerOffset += (optionTexts[_selection.highlightedIndex].length + 2) ~/ 2;
      control = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: _spaced(children)),
          Text(
            '${' ' * tunerOffset}^',
            style: TextStyle(color: theme.primary, fontWeight: FontWeight.bold),
          ),
        ],
      );
    } else {
      control = component.horizontal
          ? Row(children: _spaced(children))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            );
    }
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: _handleKey,
        child: ascii == null
            ? control
            : ascii.controlFrame(
                focused: isFocused,
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: control,
              ),
      ),
    );
  }
}

/// A compact nullable single-choice control with inline expansion.
///
/// Collapsed, it occupies one row and displays the selected label or
/// [placeholder]. Enter or Space expands it. While expanded, arrows move the
/// highlight without committing, Enter or Space chooses the highlighted
/// option and collapses, Escape or focus loss cancels unchanged, and Ctrl+U
/// clears the answer.
///
/// ### Basic usage
///
/// ```dart
/// CompactSingleSelect<String>(
///   label: 'license',
///   options: const [
///     ChoiceOption(value: 'mit', label: 'MIT'),
///     ChoiceOption(value: 'apache', label: 'Apache-2.0'),
///   ],
/// );
/// ```
///
/// ### Pre-selected answer (`initialValue`)
///
/// ```dart
/// CompactSingleSelect<String>(
///   label: 'license',
///   initialValue: 'mit',
///   options: const [
///     ChoiceOption(value: 'mit', label: 'MIT'),
///     ChoiceOption(value: 'apache', label: 'Apache-2.0'),
///   ],
/// );
/// ```
///
/// ### Empty-state prompt (`placeholder`)
///
/// Shown when the current value is `null` (default `'Select…'`):
///
/// ```dart
/// CompactSingleSelect<String>(
///   label: 'severity',
///   placeholder: 'Choose severity…',
///   options: const [
///     ChoiceOption(value: 'sev1', label: 'SEV1 - critical'),
///     ChoiceOption(value: 'sev2', label: 'SEV2 - major'),
///   ],
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// CompactSingleSelect<String>(
///   label: 'license',
///   standaloneFocused: false,
///   options: const [ChoiceOption(value: 'mit', label: 'MIT')],
/// );
/// ```
class CompactSingleSelect<T> extends StatefulFormField {
  CompactSingleSelect({
    super.key,
    required super.label,
    required List<ChoiceOption<T>> options,
    this.initialValue,
    String? placeholder,
    super.standaloneFocused,
  }) : options = _checkedOptions(options),
       placeholder = placeholder ?? 'Select…',
       usesDefaultPlaceholder = placeholder == null;

  /// The immutable configured options.
  final List<ChoiceOption<T>> options;

  /// The initial typed answer seed.
  final T? initialValue;

  /// Text shown while the control has no answer.
  final String placeholder;

  /// Whether [placeholder] came from the library default rather than an
  /// explicit host choice. ASCII theming may replace only the default's
  /// punctuation; host-supplied placeholder text is always preserved.
  final bool usesDefaultPlaceholder;

  @override
  State<CompactSingleSelect<T>> createState() => CompactSingleSelectState<T>();
}

/// Public state for [CompactSingleSelect].
class CompactSingleSelectState<T>
    extends FormFieldState<CompactSingleSelect<T>> {
  late final _selection = _SingleChoiceSelection<T>(
    component.options,
    component.initialValue,
  );
  var _isExpanded = false;

  /// The current typed answer, or null when unanswered.
  T? get value => _selection.value;

  /// Whether the inline option list is currently expanded.
  bool get isExpanded => _isExpanded;

  /// The currently highlighted option index.
  int get highlightedIndex => _selection.highlightedIndex;

  @override
  T? readValue() => _selection.value;

  @override
  String get controlKind => 'single select';

  @override
  List<FormKeyHelp> get keyHelp => const [
    FormKeyHelp(
      key: 'Enter/Space',
      description: 'Expand options or choose the highlight',
    ),
    FormKeyHelp(
      key: 'Arrow keys',
      description: 'Move the option highlight while expanded',
    ),
    FormKeyHelp(
      key: 'Escape',
      description: 'Close options without changing the answer',
    ),
    FormKeyHelp(key: 'Ctrl+U', description: 'Clear the answer'),
  ];

  @override
  String? formatValue(Object? value) {
    if (value is T) return _labelFor(component.options, value);
    return null;
  }

  void _open() {
    setState(() {
      _isExpanded = true;
      _selection.resetHighlight(component.options);
    });
  }

  bool _handleKey(KeyboardEvent event) {
    if (_isClear(event)) {
      setState(() {
        _selection.clear();
        _isExpanded = false;
      });
      return true;
    }
    if (!_isExpanded) {
      if (_isActivation(event)) {
        _open();
        return true;
      }
      return false;
    }

    if (event.logicalKey == LogicalKey.escape) {
      setState(() => _isExpanded = false);
      return true;
    }
    if (event.logicalKey == LogicalKey.tab) {
      setState(() => _isExpanded = false);
      return false;
    }
    final delta = _movementDelta(event, horizontal: false);
    if (delta != null) {
      setState(() => _selection.move(component.options, delta));
      return true;
    }
    if (_isActivation(event)) {
      setState(() {
        if (_selection.activateHighlighted(component.options)) {
          _isExpanded = false;
        }
      });
      return true;
    }
    return false;
  }

  @override
  Component build(BuildContext context) {
    // A controller-driven focus loss rebuilds this component. Discard the
    // expansion during that rebuild so no uncommitted editing state survives.
    if (!isFocused && _isExpanded) {
      _isExpanded = false;
    }
    final theme = TuiTheme.of(context);
    final ascii = AsciiChrome.maybeOf(context);
    final descriptionSeparator = AsciiChrome.generatedText(
      context,
      compatibility: ' — ',
      ascii: ' - ',
    );
    final selectedLabel = _selection.value == null
        ? null
        : _labelFor(component.options, _selection.value as T);
    final placeholder = component.usesDefaultPlaceholder && ascii != null
        ? 'Select${ascii.skin.ellipsis}'
        : component.placeholder;
    final openIndicator = ascii?.skin.selectOpen ?? '^';
    final closedIndicator = ascii?.skin.selectClosed ?? 'v';
    final selectedMarker = ascii == null ? '●' : ascii.skin.radioSelected;
    final unselectedMarker = ascii == null ? '○' : ascii.skin.radioUnselected;
    final useRadioDial =
        ascii != null &&
        ascii.ownsAnatomy(AsciiComponentAnatomy.compactSingleSelectControl);
    // A compact select has no horizontal station arrangement, so Radio Dial
    // is deliberately restrained here: the closed single-choice value carries
    // the honest selected-radio marker, but no fake spatial tuner is added.
    final closedValue = selectedLabel == null
        ? placeholder
        : useRadioDial
        ? '$selectedMarker $selectedLabel'
        : selectedLabel;
    final control = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$closedValue ${_isExpanded ? openIndicator : closedIndicator}',
          style: TextStyle(
            color: isFocused ? theme.primary : theme.onSurface,
            fontWeight: isFocused ? FontWeight.bold : FontWeight.normal,
          ),
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        ),
        if (_isExpanded)
          for (var i = 0; i < component.options.length; i++)
            _optionLine(
              theme,
              i == _selection.highlightedIndex,
              '${_selection.value == component.options[i].value ? selectedMarker : unselectedMarker} '
              '${_optionText(component.options[i], descriptionSeparator: descriptionSeparator)}',
              disabled: component.options[i].disabled,
              focusMarker: AsciiChrome.focusMarker(context),
            ),
      ],
    );
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: _handleKey,
        child: ascii == null
            ? control
            : ascii.controlFrame(
                focused: isFocused,
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: control,
              ),
      ),
    );
  }
}

/// A multiple-choice checkbox group.
///
/// The answer is `null` until the user meaningfully toggles an option or the
/// control is seeded. Selected values are exposed in user selection order as
/// an immutable list. Enter or Space toggles the highlighted enabled option,
/// arrows move without changing the answer, and Ctrl+U clears the answer.
///
/// ### Basic usage
///
/// ```dart
/// CheckboxGroup<String>(
///   label: 'channels',
///   options: const [
///     ChoiceOption(value: 'email', label: 'Email'),
///     ChoiceOption(value: 'slack', label: 'Slack'),
///   ],
/// );
/// ```
///
/// ### Pre-selected answers (`initialValues`)
///
/// ```dart
/// CheckboxGroup<String>(
///   label: 'channels',
///   initialValues: const ['email'],
///   options: const [
///     ChoiceOption(value: 'email', label: 'Email'),
///     ChoiceOption(value: 'slack', label: 'Slack'),
///   ],
/// );
/// ```
///
/// ### Selection bounds (`minSelections`, `maxSelections`)
///
/// [minSelections] and [maxSelections] define the expected selection count
/// range (`maxSelections` must be `>= minSelections`). [maxSelections] is
/// enforced interactively when toggling; [minSelections] is metadata for
/// application-owned validation:
///
/// ```dart
/// CheckboxGroup<String>(
///   label: 'top priorities',
///   minSelections: 1,
///   maxSelections: 2,
///   options: const [
///     ChoiceOption(value: 'speed', label: 'Speed'),
///     ChoiceOption(value: 'safety', label: 'Safety'),
///     ChoiceOption(value: 'cost', label: 'Cost'),
///   ],
/// );
/// ```
///
/// ### Horizontal layout (`horizontal`)
///
/// ```dart
/// CheckboxGroup<String>(
///   label: 'days',
///   horizontal: true,
///   options: const [
///     ChoiceOption(value: 'mon', label: 'Mon'),
///     ChoiceOption(value: 'wed', label: 'Wed'),
///     ChoiceOption(value: 'fri', label: 'Fri'),
///   ],
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// CheckboxGroup<String>(
///   label: 'channels',
///   standaloneFocused: false,
///   options: const [ChoiceOption(value: 'email', label: 'Email')],
/// );
/// ```
class CheckboxGroup<T> extends StatefulFormField {
  CheckboxGroup({
    super.key,
    required super.label,
    required List<ChoiceOption<T>> options,
    this.initialValues,
    int minSelections = 0,
    int? maxSelections,
    this.horizontal = false,
    super.standaloneFocused,
  }) : options = _checkedOptions(options),
       minSelections = _checkedMinSelections(minSelections),
       maxSelections = _checkedMaxSelections(minSelections, maxSelections);

  /// The immutable configured options.
  final List<ChoiceOption<T>> options;

  /// Initial selected values in first-selection order.
  final List<T>? initialValues;

  /// Minimum count expected by the application. V1 does not validate it.
  final int minSelections;

  /// Maximum selections accepted by the control's keyboard interaction.
  final int? maxSelections;

  /// Whether options are laid out horizontally and use Left/Right movement.
  final bool horizontal;

  @override
  State<CheckboxGroup<T>> createState() => CheckboxGroupState<T>();
}

/// Public state for [CheckboxGroup].
class CheckboxGroupState<T> extends FormFieldState<CheckboxGroup<T>> {
  late List<T>? _values = _initialValues();
  late int _highlightedIndex = _firstEnabledIndex(component.options);
  String? _feedback;

  /// The current selected values in user selection order, or null when the
  /// control has not been meaningfully answered.
  List<T>? get values =>
      _values == null ? null : List<T>.unmodifiable(_values!);

  /// The currently highlighted option index.
  int get highlightedIndex => _highlightedIndex;

  @override
  List<T>? readValue() => values;

  @override
  String get controlKind => 'checkbox group';

  @override
  List<FormKeyHelp> get keyHelp => const [
    FormKeyHelp(key: 'Arrow keys', description: 'Move the option highlight'),
    FormKeyHelp(
      key: 'Enter/Space',
      description: 'Toggle the highlighted option',
    ),
    FormKeyHelp(key: 'Ctrl+U', description: 'Clear all selections'),
  ];

  @override
  String? formatValue(Object? value) {
    if (value is! List) return null;
    return [
      for (final item in value)
        item is T ? _labelFor(component.options, item) : item.toString(),
    ].join(', ');
  }

  List<T>? _initialValues() =>
      _initialMultiValues(component.options, component.initialValues);

  void _toggleHighlighted() {
    final current = List<T>.of(_values ?? const []);
    final result = _toggleMultiValue(
      component.options,
      _highlightedIndex,
      current,
      component.maxSelections,
    );
    setState(() {
      if (result.changed) {
        _values = current;
      }
      _feedback = result.feedback;
    });
  }

  bool _handleKey(KeyboardEvent event) {
    final delta = _movementDelta(event, horizontal: component.horizontal);
    if (delta != null) {
      final next = _nextEnabledIndex(
        component.options,
        _highlightedIndex,
        delta,
      );
      setState(() {
        _highlightedIndex = next;
        _feedback = null;
      });
      return true;
    }
    if (_isActivation(event)) {
      _toggleHighlighted();
      return true;
    }
    if (_isClear(event)) {
      setState(() {
        _values = null;
        _feedback = null;
      });
      return true;
    }
    return false;
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final ascii = AsciiChrome.maybeOf(context);
    final descriptionSeparator = AsciiChrome.generatedText(
      context,
      compatibility: ' — ',
      ascii: ' - ',
    );
    final selected = _values ?? <T>[];
    final checkedMarker = ascii?.skin.checkboxChecked ?? '[x]';
    final uncheckedMarker = ascii?.skin.checkboxUnchecked ?? '[ ]';
    final focusMarker = AsciiChrome.focusMarker(context);
    final children = <Component>[
      for (var i = 0; i < component.options.length; i++)
        _optionLine(
          theme,
          isFocused && i == _highlightedIndex,
          '${selected.contains(component.options[i].value) ? checkedMarker : uncheckedMarker} '
          '${_optionText(component.options[i], descriptionSeparator: descriptionSeparator)}'
          '${_groupedBooleanStateReadout(ascii, selected.contains(component.options[i].value))}',
          disabled: component.options[i].disabled,
          focusMarker: focusMarker,
        ),
    ];
    final verticalOptions = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
    final useCheckboxMatrix =
        ascii != null &&
        !component.horizontal &&
        ascii.ownsAnatomy(AsciiComponentAnatomy.multiSelectOptionArrangement) &&
        _isCheckboxMatrixSuitable(component.options);
    final optionArrangement = component.horizontal
        ? Row(children: _spaced(children))
        : useCheckboxMatrix
        ? _checkboxMatrix<T>(
            ascii: ascii,
            theme: theme,
            options: component.options,
            isSelected: selected.contains,
            highlightedIndex: _highlightedIndex,
            focusActive: isFocused,
            descriptionSeparator: descriptionSeparator,
            focusMarker: focusMarker,
            fallback: verticalOptions,
          )
        : verticalOptions;
    final control = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        optionArrangement,
        if (_feedback != null)
          Text(_feedback!, style: TextStyle(color: theme.error)),
      ],
    );
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: _handleKey,
        child: ascii == null
            ? control
            : ascii.controlFrame(
                focused: isFocused,
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: control,
              ),
      ),
    );
  }
}

/// A compact nullable multiple-choice control with inline expansion.
///
/// Space toggles temporary editing state while expanded; Enter commits the
/// temporary selections in user selection order and closes. Escape, Tab, or
/// focus loss cancels uncommitted changes. Ctrl+U clears the answer to null.
///
/// ### Basic usage
///
/// ```dart
/// CompactMultiSelect<String>(
///   label: 'notify',
///   options: const [
///     ChoiceOption(value: 'slack', label: 'Slack'),
///     ChoiceOption(value: 'email', label: 'Email'),
///   ],
/// );
/// ```
///
/// ### Pre-selected answers (`initialValues`)
///
/// ```dart
/// CompactMultiSelect<String>(
///   label: 'notify',
///   initialValues: const ['slack'],
///   options: const [
///     ChoiceOption(value: 'slack', label: 'Slack'),
///     ChoiceOption(value: 'email', label: 'Email'),
///   ],
/// );
/// ```
///
/// ### Selection bounds (`minSelections`, `maxSelections`)
///
/// [minSelections] and [maxSelections] pair together to describe the valid
/// selection range. [maxSelections] caps toggling while expanded;
/// [minSelections] is preserved for application-owned validation:
///
/// ```dart
/// CompactMultiSelect<String>(
///   label: 'reviewers',
///   minSelections: 1,
///   maxSelections: 2,
///   options: const [
///     ChoiceOption(value: 'ada', label: 'Ada'),
///     ChoiceOption(value: 'grace', label: 'Grace'),
///     ChoiceOption(value: 'linus', label: 'Linus'),
///   ],
/// );
/// ```
///
/// ### Empty-state prompt (`placeholder`)
///
/// ```dart
/// CompactMultiSelect<String>(
///   label: 'tags',
///   placeholder: 'Pick tags…',
///   options: const [
///     ChoiceOption(value: 'cli', label: 'CLI'),
///     ChoiceOption(value: 'tui', label: 'TUI'),
///   ],
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// CompactMultiSelect<String>(
///   label: 'tags',
///   standaloneFocused: false,
///   options: const [ChoiceOption(value: 'cli', label: 'CLI')],
/// );
/// ```
class CompactMultiSelect<T> extends StatefulFormField {
  CompactMultiSelect({
    super.key,
    required super.label,
    required List<ChoiceOption<T>> options,
    this.initialValues,
    int minSelections = 0,
    int? maxSelections,
    String? placeholder,
    super.standaloneFocused,
  }) : options = _checkedOptions(options),
       minSelections = _checkedMinSelections(minSelections),
       maxSelections = _checkedMaxSelections(minSelections, maxSelections),
       placeholder = placeholder ?? 'Select…',
       usesDefaultPlaceholder = placeholder == null;

  /// The immutable configured options.
  final List<ChoiceOption<T>> options;

  /// Initial selected values in first-selection order.
  final List<T>? initialValues;

  /// Minimum count expected by the application. V1 does not validate it.
  final int minSelections;

  /// Maximum selections accepted by the control's keyboard interaction.
  final int? maxSelections;

  /// Text shown while the control has no answer.
  final String placeholder;

  /// Whether [placeholder] came from the library default rather than an
  /// explicit host choice. ASCII theming may replace only the default's
  /// punctuation; host-supplied placeholder text is always preserved.
  final bool usesDefaultPlaceholder;

  @override
  State<CompactMultiSelect<T>> createState() => CompactMultiSelectState<T>();
}

/// Public state for [CompactMultiSelect].
class CompactMultiSelectState<T> extends FormFieldState<CompactMultiSelect<T>> {
  late List<T>? _values = _initialValues();
  var _temporaryValues = <T>[];
  late int _highlightedIndex = _firstEnabledIndex(component.options);
  var _isExpanded = false;
  String? _feedback;

  /// The committed selected values in user selection order, or null when
  /// unanswered.
  List<T>? get values =>
      _values == null ? null : List<T>.unmodifiable(_values!);

  /// Whether the inline option list is currently expanded.
  bool get isExpanded => _isExpanded;

  /// The currently highlighted option index.
  int get highlightedIndex => _highlightedIndex;

  @override
  List<T>? readValue() => values;

  @override
  String get controlKind => 'multi select';

  @override
  List<FormKeyHelp> get keyHelp => const [
    FormKeyHelp(
      key: 'Enter/Space',
      description: 'Expand options or commit selections',
    ),
    FormKeyHelp(
      key: 'Arrow keys',
      description: 'Move the option highlight while expanded',
    ),
    FormKeyHelp(
      key: 'Escape',
      description: 'Close options without committing changes',
    ),
    FormKeyHelp(key: 'Ctrl+U', description: 'Clear all selections'),
  ];

  @override
  String? formatValue(Object? value) {
    if (value is! List) return null;
    return [
      for (final item in value)
        item is T ? _labelFor(component.options, item) : item.toString(),
    ].join(', ');
  }

  List<T>? _initialValues() =>
      _initialMultiValues(component.options, component.initialValues);

  void _open() {
    setState(() {
      _temporaryValues = List<T>.of(_values ?? const []);
      _highlightedIndex = _firstEnabledIndex(component.options);
      _isExpanded = true;
      _feedback = null;
    });
  }

  void _cancel() {
    _isExpanded = false;
    _temporaryValues = <T>[];
    _feedback = null;
  }

  void _toggleHighlighted() {
    final result = _toggleMultiValue(
      component.options,
      _highlightedIndex,
      _temporaryValues,
      component.maxSelections,
    );
    setState(() => _feedback = result.feedback);
  }

  bool _handleKey(KeyboardEvent event) {
    if (_isClear(event)) {
      setState(() {
        _values = null;
        _cancel();
      });
      return true;
    }
    if (!_isExpanded) {
      if (_isActivation(event)) {
        _open();
        return true;
      }
      return false;
    }

    if (event.logicalKey == LogicalKey.escape) {
      setState(_cancel);
      return true;
    }
    if (event.logicalKey == LogicalKey.tab) {
      setState(_cancel);
      return false;
    }
    final delta = _movementDelta(event, horizontal: false);
    if (delta != null) {
      final next = _nextEnabledIndex(
        component.options,
        _highlightedIndex,
        delta,
      );
      setState(() {
        _highlightedIndex = next;
        _feedback = null;
      });
      return true;
    }
    if (event.logicalKey == LogicalKey.space) {
      _toggleHighlighted();
      return true;
    }
    if (event.logicalKey == LogicalKey.enter) {
      setState(() {
        _values = List<T>.of(_temporaryValues);
        _isExpanded = false;
        _temporaryValues = <T>[];
        _feedback = null;
      });
      return true;
    }
    return false;
  }

  @override
  Component build(BuildContext context) {
    // Focus loss cancels uncommitted expansion state. The base state has
    // already scheduled this rebuild in response to the controller change.
    if (!isFocused && _isExpanded) {
      _cancel();
    }
    final theme = TuiTheme.of(context);
    final ascii = AsciiChrome.maybeOf(context);
    final descriptionSeparator = AsciiChrome.generatedText(
      context,
      compatibility: ' — ',
      ascii: ' - ',
    );
    final placeholder = component.usesDefaultPlaceholder && ascii != null
        ? 'Select${ascii.skin.ellipsis}'
        : component.placeholder;
    final summary = _values == null
        ? placeholder
        : _values!.isEmpty
        ? '(empty selection)'
        : _labelsFor(component.options, _values!).join(', ');
    final openIndicator = ascii?.skin.selectOpen ?? '^';
    final closedIndicator = ascii?.skin.selectClosed ?? 'v';
    final checkedMarker = ascii?.skin.checkboxChecked ?? '[x]';
    final uncheckedMarker = ascii?.skin.checkboxUnchecked ?? '[ ]';
    final focusMarker = AsciiChrome.focusMarker(context);
    final expandedChildren = <Component>[
      for (var i = 0; i < component.options.length; i++)
        _optionLine(
          theme,
          i == _highlightedIndex,
          '${_temporaryValues.contains(component.options[i].value) ? checkedMarker : uncheckedMarker} '
          '${_optionText(component.options[i], descriptionSeparator: descriptionSeparator)}'
          '${_groupedBooleanStateReadout(ascii, _temporaryValues.contains(component.options[i].value))}',
          disabled: component.options[i].disabled,
          focusMarker: focusMarker,
        ),
    ];
    final verticalExpandedOptions = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: expandedChildren,
    );
    final useCheckboxMatrix =
        _isExpanded &&
        ascii != null &&
        ascii.ownsAnatomy(AsciiComponentAnatomy.multiSelectOptionArrangement) &&
        _isCheckboxMatrixSuitable(component.options);
    final expandedOptionSurface = useCheckboxMatrix
        ? _checkboxMatrix<T>(
            ascii: ascii,
            theme: theme,
            options: component.options,
            isSelected: _temporaryValues.contains,
            highlightedIndex: _highlightedIndex,
            focusActive: isFocused,
            descriptionSeparator: descriptionSeparator,
            focusMarker: focusMarker,
            fallback: verticalExpandedOptions,
          )
        : verticalExpandedOptions;
    final control = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$summary ${_isExpanded ? openIndicator : closedIndicator}',
          style: TextStyle(
            color: isFocused ? theme.primary : theme.onSurface,
            fontWeight: isFocused ? FontWeight.bold : FontWeight.normal,
          ),
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        ),
        if (_isExpanded) expandedOptionSurface,
        if (_isExpanded)
          Text(
            ' Enter=done Escape=cancel',
            style: TextStyle(color: theme.outline),
          ),
        if (_feedback != null)
          Text(_feedback!, style: TextStyle(color: theme.error)),
      ],
    );
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: _handleKey,
        child: ascii == null
            ? control
            : ascii.controlFrame(
                focused: isFocused,
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: control,
              ),
      ),
    );
  }
}

List<ChoiceOption<T>> _checkedOptions<T>(List<ChoiceOption<T>> options) {
  final seen = <T>{};
  for (final option in options) {
    if (!seen.add(option.value)) {
      throw ArgumentError.value(
        option.value,
        'options',
        'Duplicate choice option value',
      );
    }
  }
  return List<ChoiceOption<T>>.unmodifiable(options);
}

int _checkedMinSelections(int minSelections) {
  if (minSelections < 0) {
    throw RangeError.value(
      minSelections,
      'minSelections',
      'Must not be negative',
    );
  }
  return minSelections;
}

int? _checkedMaxSelections(int minSelections, int? maxSelections) {
  if (maxSelections == null) {
    return null;
  }
  if (maxSelections < minSelections) {
    throw RangeError.value(
      maxSelections,
      'maxSelections',
      'Must be greater than or equal to minSelections',
    );
  }
  return maxSelections;
}

final class _MultiToggleResult {
  const _MultiToggleResult({required this.changed, this.feedback});

  final bool changed;
  final String? feedback;
}

List<T>? _initialMultiValues<T>(
  List<ChoiceOption<T>> options,
  List<T>? explicitInitialValues,
) {
  if (explicitInitialValues != null) {
    return _deduplicated(explicitInitialValues);
  }
  final flagged = [
    for (final option in options)
      if (option.initiallySelected) option.value,
  ];
  return flagged.isEmpty ? null : _deduplicated(flagged);
}

_MultiToggleResult _toggleMultiValue<T>(
  List<ChoiceOption<T>> options,
  int index,
  List<T> values,
  int? maxSelections,
) {
  if (index < 0 || options[index].disabled) {
    return const _MultiToggleResult(changed: false);
  }
  final value = options[index].value;
  if (values.contains(value)) {
    values.remove(value);
    return const _MultiToggleResult(changed: true);
  }
  if (maxSelections != null && values.length >= maxSelections) {
    return _MultiToggleResult(
      changed: false,
      feedback:
          'At most $maxSelections ${maxSelections == 1 ? 'selection' : 'selections'}.',
    );
  }
  values.add(value);
  return const _MultiToggleResult(changed: true);
}

T? _initiallySelectedValue<T>(List<ChoiceOption<T>> options) {
  for (final option in options) {
    if (option.initiallySelected) {
      return option.value;
    }
  }
  return null;
}

List<T> _deduplicated<T>(Iterable<T> values) {
  final result = <T>[];
  for (final value in values) {
    if (!result.contains(value)) {
      result.add(value);
    }
  }
  return result;
}

bool _isActivation(KeyboardEvent event) {
  return event.logicalKey == LogicalKey.enter ||
      event.logicalKey == LogicalKey.space;
}

bool _isClear(KeyboardEvent event) {
  return event.matches(LogicalKey.keyU, ctrl: true);
}

int? _movementDelta(KeyboardEvent event, {required bool horizontal}) {
  final forward = horizontal ? LogicalKey.arrowRight : LogicalKey.arrowDown;
  final backward = horizontal ? LogicalKey.arrowLeft : LogicalKey.arrowUp;
  if (event.logicalKey == forward) {
    return 1;
  }
  if (event.logicalKey == backward) {
    return -1;
  }
  return null;
}

int _firstEnabledIndex<T>(List<ChoiceOption<T>> options) {
  for (var i = 0; i < options.length; i++) {
    if (!options[i].disabled) {
      return i;
    }
  }
  return -1;
}

int _initialHighlight<T>(List<ChoiceOption<T>> options, T? selected) {
  if (selected != null) {
    for (var i = 0; i < options.length; i++) {
      if (!options[i].disabled && options[i].value == selected) {
        return i;
      }
    }
  }
  return _firstEnabledIndex(options);
}

int _nextEnabledIndex<T>(
  List<ChoiceOption<T>> options,
  int current,
  int delta,
) {
  if (options.isEmpty) {
    return -1;
  }
  var index = current;
  for (var step = 0; step < options.length; step++) {
    index = (index + delta) % options.length;
    if (!options[index].disabled) {
      return index;
    }
  }
  return current.clamp(-1, options.length - 1);
}

String _optionText<T>(
  ChoiceOption<T> option, {
  String descriptionSeparator = ' — ',
}) {
  final description = option.description;
  final suffix = option.disabled ? ' (unavailable)' : '';
  return description == null
      ? '${option.label}$suffix'
      : '${option.label}$descriptionSeparator$description$suffix';
}

String _labelFor<T>(List<ChoiceOption<T>> options, T value) {
  for (final option in options) {
    if (option.value == value) {
      return option.label;
    }
  }
  return value.toString();
}

List<String> _labelsFor<T>(List<ChoiceOption<T>> options, Iterable<T> values) {
  return [for (final value in values) _labelFor(options, value)];
}

/// The Cockpit Checklist state readout for one grouped boolean row, or an
/// empty string when no treatment owns the grouped-state-row surface.
///
/// The readout is honest: it restates the option's real selected state in
/// checklist on/off language without changing selection semantics.
String _groupedBooleanStateReadout(AsciiChrome? ascii, bool selected) {
  if (ascii == null ||
      ascii.treatmentOwning(AsciiComponentAnatomy.groupedBooleanStateRows) !=
          AsciiComponentTreatment.cockpitChecklist) {
    return '';
  }
  return selected ? ' [ON]' : ' [off]';
}

bool _isCheckboxMatrixSuitable<T>(List<ChoiceOption<T>> options) {
  if (options.length < 4) {
    return false;
  }
  for (final option in options) {
    // Descriptions make cells wide and uneven, while non-ASCII terminal-width
    // semantics make fixed grid padding unreliable. Both cases honestly use
    // the neutral ASCII row arrangement instead of a misleading matrix.
    if (option.description != null ||
        option.label.runes.any((rune) => rune < 0x20 || rune > 0x7e)) {
      return false;
    }
  }
  return true;
}

Component _checkboxMatrix<T>({
  required AsciiChrome ascii,
  required TuiThemeData theme,
  required List<ChoiceOption<T>> options,
  required bool Function(T value) isSelected,
  required int highlightedIndex,
  required bool focusActive,
  required String descriptionSeparator,
  required String focusMarker,
  required Component fallback,
}) {
  final frame = ascii.skin.controlFrame;
  final cellTexts = <String>[
    for (var i = 0; i < options.length; i++)
      '${focusActive && i == highlightedIndex ? focusMarker : ' '} '
          '${isSelected(options[i].value) ? ascii.skin.checkboxChecked : ascii.skin.checkboxUnchecked} '
          '${_optionText(options[i], descriptionSeparator: descriptionSeparator)}'
          '${_groupedBooleanStateReadout(ascii, isSelected(options[i].value))}',
  ];
  var maxTextWidth = 0;
  for (final text in cellTexts) {
    if (text.length > maxTextWidth) {
      maxTextWidth = text.length;
    }
  }
  final cellWidth = maxTextWidth + 2;

  return LayoutBuilder(
    builder: (context, constraints) {
      final availableWidth = constraints.hasBoundedWidth
          ? constraints.maxWidth.floor()
          : cellWidth * 2 + 3;
      var columns = ((availableWidth - 1) ~/ (cellWidth + 1)).clamp(1, 3);
      if (columns > options.length) {
        columns = options.length;
      }
      if (columns < 2) {
        return fallback;
      }
      final rows = (options.length + columns - 1) ~/ columns;
      columns = (options.length + rows - 1) ~/ rows;
      if (columns < 2) {
        return fallback;
      }

      // Internal grid intersections are tee junctions, not corners. The skin
      // model has no tee role, so the matrix uses the coherent printable-ASCII
      // tee `+` rather than reusing slash/caret/blank corner glyphs, and
      // composes every rule through the shared junction-aware rule builder.
      const tee = '+';
      final ruleWidth = columns * cellWidth + columns + 1;
      final joints = <int, String>{
        for (var joint = 1; joint < columns; joint++)
          joint * (cellWidth + 1): tee,
      };

      String rule({required String leading, required String trailing}) {
        return buildAsciiHorizontalRule(
          width: ruleWidth,
          glyph: frame.horizontal,
          leadingJoint: leading,
          trailingJoint: trailing,
          joints: joints,
        );
      }

      final borderStyle = TextStyle(color: theme.outlineVariant);
      final topRule = rule(leading: frame.topLeft, trailing: frame.topRight);
      final middleRule = rule(leading: tee, trailing: tee);
      final bottomRule = rule(
        leading: frame.bottomLeft,
        trailing: frame.bottomRight,
      );
      final children = <Component>[Text(topRule, style: borderStyle)];

      for (var row = 0; row < rows; row++) {
        children.add(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(frame.vertical, style: borderStyle),
              for (var column = 0; column < columns; column++) ...[
                () {
                  final index = column * rows + row;
                  final hasOption = index < options.length;
                  final text = hasOption
                      ? cellTexts[index].padRight(cellWidth)
                      : ' ' * cellWidth;
                  final disabled = hasOption && options[index].disabled;
                  final highlighted =
                      hasOption && focusActive && index == highlightedIndex;
                  return SizedBox(
                    width: cellWidth.toDouble(),
                    child: Text(
                      text,
                      maxLines: 1,
                      style: TextStyle(
                        color: disabled
                            ? theme.outline
                            : highlighted
                            ? theme.onPrimary
                            : theme.onSurface,
                        backgroundColor: highlighted ? theme.primary : null,
                        fontWeight: highlighted
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  );
                }(),
                Text(frame.vertical, style: borderStyle),
              ],
            ],
          ),
        );
        children.add(
          Text(row == rows - 1 ? bottomRule : middleRule, style: borderStyle),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      );
    },
  );
}

Component _optionLine<T>(
  TuiThemeData theme,
  bool highlighted,
  String text, {
  bool disabled = false,
  String focusMarker = '>',
}) {
  return Text(
    '${highlighted ? focusMarker : ' '} $text',
    style: TextStyle(
      color: disabled
          ? theme.outline
          : highlighted
          ? theme.onPrimary
          : theme.onSurface,
      backgroundColor: highlighted ? theme.primary : null,
      fontWeight: highlighted ? FontWeight.bold : FontWeight.normal,
    ),
  );
}

List<Component> _spaced(List<Component> children) {
  if (children.length < 2) {
    return children;
  }
  return [
    for (var i = 0; i < children.length; i++) ...[
      if (i > 0) const SizedBox(width: 1),
      children[i],
    ],
  ];
}
