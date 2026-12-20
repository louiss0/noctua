import 'package:nocterm/nocterm.dart';

import '../ascii/ascii_chrome.dart';
import '../core/field_shell.dart';
import '../core/form_controller.dart';
import '../core/form_field.dart';
import '../core/form_overflow.dart';
import 'choice_fields.dart';

enum _PickerFocusArea { query, results }

/// Shared configuration for the closed-choice filter picker fields.
abstract class _FilterChoiceField<T> extends StatefulFormField {
  const _FilterChoiceField({
    super.key,
    required super.label,
    required this.options,
    super.explanation,
    super.standaloneFocused,
  });

  /// The immutable configured options.
  final List<ChoiceOption<T>> options;
}

/// Maximum result rows shown at once before terminal-height constraints are
/// applied. Longer lists keep the highlight in a bounded moving viewport.
const _maximumVisibleResults = 5;

/// Shared query, highlight, focus-area, windowing, and keyboard mechanics
/// for the filter picker fields. Answer ownership stays in the concrete
/// single- or multiple-choice state.
abstract class _FilterChoiceState<T, C extends _FilterChoiceField<T>>
    extends FormFieldState<C> {
  var _open = false;
  var _focusArea = _PickerFocusArea.query;
  var _query = '';
  var _queryCursor = 0;
  var _highlightedIndex = -1;
  var _resultWindowStart = 0;
  int? _currentResultExtent;

  bool get _isMultiple;

  @override
  bool get capturesInput => _open;

  /// Copies the committed answer into the picker's provisional draft.
  void _openDraft();

  /// Commits the current draft to the field-owned answer.
  void _commitDraft();

  /// Drops draft references after either commit or cancellation.
  void _discardDraft();

  /// Clears the committed answer while the picker is closed.
  void _clearCommittedAnswer();

  /// Activates the highlighted enabled row in the way appropriate to the
  /// editing model. Single choice chooses it; multiple choice toggles it.
  void _activateHighlighted();

  /// The preferred row when the picker opens, normally the committed answer.
  int _preferredHighlightIndex();

  /// Whether [option] is selected in the current draft.
  bool _draftContains(ChoiceOption<T> option);

  /// Builds the closed committed-answer summary.
  Component _buildClosedSummary(BuildContext context, TuiThemeData theme);

  /// Multiple-choice fields may render transient toggle feedback.
  String? get _pickerFeedback => null;

  List<int> get _visibleIndexes {
    final normalized = _query.trim().toLowerCase();
    return [
      for (var index = 0; index < component.options.length; index++)
        if (normalized.isEmpty ||
            component.options[index].label.toLowerCase().contains(normalized) ||
            (component.options[index].description?.toLowerCase().contains(
                  normalized,
                ) ??
                false))
          index,
    ];
  }

  int _firstEnabledVisible(List<int> visible) {
    for (final index in visible) {
      if (!component.options[index].disabled) return index;
    }
    return -1;
  }

  void _openPicker() {
    setState(() {
      _open = true;
      _openDraft();
      _query = '';
      _queryCursor = 0;
      _focusArea = _PickerFocusArea.query;
      final visible = _visibleIndexes;
      final preferred = _preferredHighlightIndex();
      _highlightedIndex = visible.contains(preferred)
          ? preferred
          : _firstEnabledVisible(visible);
      _resultWindowStart = 0;
      _ensureHighlightVisible();
    });
  }

  void _closePicker({required bool commit}) {
    setState(() {
      if (commit) {
        _commitDraft();
      }
      _discardDraft();
      _open = false;
      _query = '';
      _queryCursor = 0;
      _focusArea = _PickerFocusArea.query;
    });
  }

  void _replaceQuery(String query, int cursor) {
    _query = query;
    _queryCursor = cursor.clamp(0, _query.length);
    _highlightedIndex = _firstEnabledVisible(_visibleIndexes);
    _resultWindowStart = 0;
    _ensureHighlightVisible();
  }

  void _insertQueryText(String text) {
    _replaceQuery(
      _query.substring(0, _queryCursor) + text + _query.substring(_queryCursor),
      _queryCursor + text.length,
    );
  }

  void _moveHighlight(int delta) {
    final visible = _visibleIndexes;
    final enabled = [
      for (final index in visible)
        if (!component.options[index].disabled) index,
    ];
    if (enabled.isEmpty) {
      _highlightedIndex = -1;
      return;
    }
    final current = enabled.indexOf(_highlightedIndex);
    _highlightedIndex = current < 0
        ? enabled.first
        : enabled[(current + delta + enabled.length) % enabled.length];
    _ensureHighlightVisible();
  }

  void _ensureHighlightVisible() {
    final visible = _visibleIndexes;
    if (_highlightedIndex < 0) return;
    final position = visible.indexOf(_highlightedIndex);
    if (position < 0) return;
    final extent = _currentResultExtent ?? _maximumVisibleResults;
    if (position < _resultWindowStart) {
      _resultWindowStart = position;
    } else if (position >= _resultWindowStart + extent) {
      _resultWindowStart = position - extent + 1;
    }
  }

  bool _handleClosedKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.enter) {
      _openPicker();
      return true;
    }
    if (event.matches(LogicalKey.keyU, ctrl: true)) {
      setState(_clearCommittedAnswer);
      return true;
    }
    return false;
  }

  bool _handleQueryKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.enter) {
      setState(() => _focusArea = _PickerFocusArea.results);
      return true;
    }
    if (event.logicalKey == LogicalKey.backspace) {
      if (_queryCursor > 0) {
        setState(() {
          _replaceQuery(
            _query.substring(0, _queryCursor - 1) +
                _query.substring(_queryCursor),
            _queryCursor - 1,
          );
        });
      }
      return true;
    }
    if (event.logicalKey == LogicalKey.delete) {
      if (_queryCursor < _query.length) {
        setState(() {
          _replaceQuery(
            _query.substring(0, _queryCursor) +
                _query.substring(_queryCursor + 1),
            _queryCursor,
          );
        });
      }
      return true;
    }
    if (event.logicalKey == LogicalKey.arrowLeft) {
      setState(() => _queryCursor = (_queryCursor - 1).clamp(0, _query.length));
      return true;
    }
    if (event.logicalKey == LogicalKey.arrowRight) {
      setState(() => _queryCursor = (_queryCursor + 1).clamp(0, _query.length));
      return true;
    }
    if (event.logicalKey == LogicalKey.home) {
      setState(() => _queryCursor = 0);
      return true;
    }
    if (event.logicalKey == LogicalKey.end) {
      setState(() => _queryCursor = _query.length);
      return true;
    }
    final character =
        event.character ?? (event.logicalKey == LogicalKey.space ? ' ' : null);
    if (character != null &&
        character.isNotEmpty &&
        !event.isControlPressed &&
        !event.isAltPressed &&
        !event.isMetaPressed) {
      setState(() => _insertQueryText(character));
    }
    return true;
  }

  bool _handleResultsKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.arrowUp) {
      setState(() => _moveHighlight(-1));
      return true;
    }
    if (event.logicalKey == LogicalKey.arrowDown) {
      setState(() => _moveHighlight(1));
      return true;
    }
    if (_isMultiple && event.logicalKey == LogicalKey.space) {
      _activateHighlighted();
      return true;
    }
    if (event.logicalKey == LogicalKey.enter) {
      if (_isMultiple) {
        _closePicker(commit: true);
      } else {
        _activateHighlighted();
      }
      return true;
    }
    return true;
  }

  bool _handleOpenKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.escape) {
      _closePicker(commit: false);
      return true;
    }
    if (event.logicalKey == LogicalKey.tab) {
      setState(() {
        _focusArea = _focusArea == _PickerFocusArea.query
            ? _PickerFocusArea.results
            : _PickerFocusArea.query;
      });
      return true;
    }
    return _focusArea == _PickerFocusArea.query
        ? _handleQueryKey(event)
        : _handleResultsKey(event);
  }

  bool _handleKey(KeyboardEvent event) {
    return _open ? _handleOpenKey(event) : _handleClosedKey(event);
  }

  List<FormKeyHelp> _openKeyHelp() {
    return [
      const FormKeyHelp(
        key: 'Tab/Shift+Tab',
        description: 'Move between the query and results',
      ),
      const FormKeyHelp(
        key: 'Arrow keys',
        description: 'Move the result highlight',
      ),
      if (_isMultiple)
        const FormKeyHelp(
          key: 'Space',
          description:
              'Toggle the highlighted result while results are focused',
        ),
      FormKeyHelp(
        key: 'Enter',
        description: _isMultiple
            ? 'Confirm the selected results'
            : 'Choose the highlighted result',
      ),
      const FormKeyHelp(
        key: 'Escape',
        description: 'Discard changes and close',
      ),
    ];
  }

  @override
  FormFieldHelp get fieldHelp {
    final multiple = _isMultiple;
    final base = multiple
        ? 'Filters ${component.options.length} configured options by typing '
              'a query; the answer lists the selected option values in the '
              'order they were selected, or null until one is confirmed. '
              'An explicitly confirmed empty selection stays distinct from '
              'unanswered.'
        : 'Filters ${component.options.length} configured options by typing '
              'a query; the answer is the selected option value or null '
              'while unanswered. Disabled options cannot be chosen.';
    final pickerState = _open
        ? multiple
              ? ' The picker is open: the draft selection is committed only '
                    'by Enter; Escape discards it.'
              : ' The picker is open: the highlighted result is committed '
                    'only by Enter; Escape discards it.'
        : ' The picker is closed: Enter opens it and Ctrl+U clears the '
              'committed answer.';
    const closedKeys = [
      FormKeyHelp(key: 'Enter', description: 'Open the filter picker'),
      FormKeyHelp(key: 'Ctrl+U', description: 'Clear the answer'),
    ];
    return composeFieldHelp(
      explanation: '$base$pickerState',
      applicationExplanation: component.explanation,
      keys: _open ? [..._openKeyHelp(), ...closedKeys] : closedKeys,
    );
  }

  Component _picker(
    BuildContext context,
    TuiThemeData theme,
    int resultExtent,
  ) {
    final ascii = AsciiChrome.maybeOf(context);
    final separator = AsciiChrome.generatedText(
      context,
      compatibility: ' — ',
      ascii: ' - ',
    );
    final cursor = AsciiChrome.generatedText(
      context,
      compatibility: '█',
      ascii: '_',
    );
    final resultFocusMarker = AsciiChrome.generatedText(
      context,
      compatibility: '›',
      ascii: '>',
    );
    final keySeparator = AsciiChrome.generatedText(
      context,
      compatibility: ' · ',
      ascii: ' | ',
    );
    final selectedMarker = ascii == null
        ? (_isMultiple ? '[x]' : '(•)')
        : _isMultiple
        ? ascii.skin.checkboxChecked
        : ascii.skin.radioSelected;
    final unselectedMarker = ascii == null
        ? (_isMultiple ? '[ ]' : '( )')
        : _isMultiple
        ? ascii.skin.checkboxUnchecked
        : ascii.skin.radioUnselected;
    final visible = _visibleIndexes;
    final extent = resultExtent;
    var start = _resultWindowStart.clamp(0, visible.length);
    final highlightedPosition = visible.indexOf(_highlightedIndex);
    if (highlightedPosition >= 0) {
      if (highlightedPosition < start) {
        start = highlightedPosition;
      } else if (highlightedPosition >= start + extent) {
        start = highlightedPosition - extent + 1;
      }
      start = start.clamp(0, visible.length);
    }
    final end = (start + extent).clamp(0, visible.length);
    final rows = <Component>[
      Text(
        'Search options: $_query${_focusArea == _PickerFocusArea.query ? cursor : ''}',
        style: TextStyle(
          color: _focusArea == _PickerFocusArea.query
              ? theme.primary
              : theme.onSurface,
        ),
      ),
    ];
    if (visible.isEmpty) {
      rows.add(
        Text(
          'No results match the query',
          style: TextStyle(color: theme.outlineVariant),
        ),
      );
    } else {
      for (var position = start; position < end; position++) {
        final index = visible[position];
        final option = component.options[index];
        final highlighted = index == _highlightedIndex;
        final selected = _draftContains(option);
        final description = option.description;
        final text = description == null || description.isEmpty
            ? option.label
            : '${option.label}$separator$description';
        rows.add(
          Text(
            '${highlighted && _focusArea == _PickerFocusArea.results ? resultFocusMarker : ' '} '
            '${selected ? selectedMarker : unselectedMarker} $text',
            style: TextStyle(
              color: option.disabled
                  ? theme.outlineVariant
                  : highlighted && _focusArea == _PickerFocusArea.results
                  ? theme.primary
                  : theme.onSurface,
              fontWeight: highlighted ? FontWeight.bold : null,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        );
      }
    }
    final feedback = _pickerFeedback;
    rows.add(
      feedback != null
          ? Text(feedback, style: TextStyle(color: theme.error))
          : Text(
              _focusArea == _PickerFocusArea.query
                  ? 'Focus: query$separator'
                        '${_isMultiple ? 'Space types' : 'type to filter'}'
                        '${keySeparator}Tab results${keySeparator}Enter results'
                        '${keySeparator}Esc cancel'
                  : 'Focus: results$separator'
                        'arrows move$keySeparator'
                        '${_isMultiple ? 'Space toggles' : 'Enter chooses'}'
                        '${_isMultiple ? '${keySeparator}Enter confirm' : ''}'
                        '${keySeparator}Shift+Tab query${keySeparator}Esc cancel',
              style: TextStyle(color: theme.outlineVariant),
            ),
    );
    final picker = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: rows,
    );
    return ascii == null
        ? Container(
            decoration: BoxDecoration(
              border: BoxBorder.all(
                color: theme.outline,
                style: BoxBorderStyle.rounded,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: picker,
          )
        : ascii.controlFrame(
            focused: true,
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: picker,
          );
  }

  ({bool above, bool overlapsAnchor, int resultExtent, double height})
  _pickerPlacement() {
    const chromeRows = 4;
    final visibleCount = _visibleIndexes.length;
    final desiredRows = visibleCount == 0
        ? 1
        : visibleCount < _maximumVisibleResults
        ? visibleCount
        : _maximumVisibleResults;
    final fallbackHeight = (desiredRows + chromeRows).toDouble();
    final geometry = _measureAnchorGeometry();
    if (geometry == null) {
      return (
        above: false,
        overlapsAnchor: false,
        resultExtent: desiredRows,
        height: fallbackHeight,
      );
    }

    final belowSpace = (geometry.bottomBound - geometry.summaryBottom)
        .clamp(0.0, double.infinity)
        .toDouble();
    final adjacentAboveSpace = (geometry.summaryTop - geometry.topBound)
        .clamp(0.0, double.infinity)
        .toDouble();
    const minimumHeight = chromeRows + 1.0;
    final belowViable = belowSpace >= minimumHeight;
    final above = !belowViable && adjacentAboveSpace >= belowSpace;
    final overlapsAnchor = above && adjacentAboveSpace < minimumHeight;
    final aboveSpace = adjacentAboveSpace + (overlapsAnchor ? 1 : 0);
    final availableSpace = above ? aboveSpace : belowSpace;
    final fittedRows = (availableSpace - chromeRows).floor();
    final resultExtent = fittedRows < 1
        ? 1
        : fittedRows < desiredRows
        ? fittedRows
        : desiredRows;
    final actualRows = visibleCount == 0
        ? 1
        : visibleCount < resultExtent
        ? visibleCount
        : resultExtent;
    _currentResultExtent = resultExtent;
    return (
      above: above,
      overlapsAnchor: overlapsAnchor,
      resultExtent: resultExtent,
      height: (actualRows + chromeRows).toDouble(),
    );
  }

  ({
    double summaryTop,
    double summaryBottom,
    double topBound,
    double bottomBound,
  })?
  _measureAnchorGeometry() {
    RenderObject? renderObject;

    void visit(Element element) {
      if (renderObject != null) {
        return;
      }
      if (element is RenderObjectElement) {
        renderObject = element.renderObject;
        return;
      }
      element.visitChildren(visit);
    }

    context.visitChildElements(visit);
    final measured = renderObject;
    if (measured == null || !measured.hasSize) {
      return null;
    }

    var top = 0.0;
    double? screenHeight;
    RenderObject? current = measured;
    while (current != null) {
      final parentData = current.parentData;
      if (parentData is BoxParentData) {
        top += parentData.offset.dy;
      }
      final parent = current.parent;
      if (parent == null && current.hasSize) {
        screenHeight = current.size.height;
      }
      current = parent;
    }
    if (screenHeight == null) {
      return null;
    }

    final coordinator = FormOverflowScope.maybeOf(context)?.coordinator;
    final scrollOffset = coordinator?.controller.offset ?? 0.0;
    final fieldTop = top - scrollOffset;
    final summaryTop = fieldTop + 2;
    final viewportTop = coordinator?.viewportTop;
    final viewportExtent = coordinator?.viewportBodyExtent;
    final topBound = viewportTop ?? 0.0;
    final bottomBound = viewportTop != null && viewportExtent != null
        ? viewportTop + viewportExtent
        : screenHeight;
    return (
      summaryTop: summaryTop,
      summaryBottom: summaryTop + 1,
      topBound: topBound,
      bottomBound: bottomBound,
    );
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final summary = _buildClosedSummary(context, theme);
    Component control = summary;
    if (_open) {
      final placement = _pickerPlacement();
      final picker = _picker(context, theme, placement.resultExtent);
      control = placement.above
          ? Stack(
              clipBehavior: Clip.none,
              children: [
                summary,
                Positioned(
                  left: 0,
                  top: -placement.height + (placement.overlapsAnchor ? 1 : 0),
                  child: picker,
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [summary, picker],
            );
    }
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: _handleKey,
        child: control,
      ),
    );
  }
}

/// A compact single-choice field with a type-ahead picker.
///
/// The field stays closed to one committed-answer summary row. Enter opens
/// an anchored picker owned by the field; Escape discards provisional work,
/// and Enter commits the highlighted enabled result. The answer is `null`
/// until a result is committed or the field is seeded.
///
/// ### Basic usage (`label`, `options`)
///
/// ```dart
/// FilterSelect(
///   label: 'environment',
///   options: const [
///     ChoiceOption(value: 'dev', label: 'Development'),
///     ChoiceOption(value: 'prod', label: 'Production'),
///   ],
/// )
/// ```
///
/// ### Seed a selection (`initialValue`)
///
/// ```dart
/// FilterSelect(
///   label: 'environment',
///   initialValue: 'dev',
///   options: const [
///     ChoiceOption(value: 'dev', label: 'Development'),
///     ChoiceOption(value: 'prod', label: 'Production'),
///   ],
/// )
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// Outside a form, set [standaloneFocused] to control whether the field is
/// initially keyboard-focused. Inside a form the controller owns focus.
///
/// ```dart
/// FilterSelect(
///   label: 'environment',
///   standaloneFocused: false,
///   options: const [
///     ChoiceOption(value: 'dev', label: 'Development'),
///   ],
/// )
/// ```
class FilterSelect<T> extends _FilterChoiceField<T> {
  FilterSelect({
    super.key,
    required super.label,
    required List<ChoiceOption<T>> options,
    this.initialValue,
    super.explanation,
    super.standaloneFocused,
  }) : super(options: _checkedFilterOptions(options));

  /// The initial typed answer seed. Later edits are owned by the component.
  final T? initialValue;

  @override
  State<FilterSelect<T>> createState() => FilterSelectState<T>();
}

/// Public state for [FilterSelect], exposing its current typed answer.
class FilterSelectState<T> extends _FilterChoiceState<T, FilterSelect<T>> {
  late T? _value =
      component.initialValue ??
      _initiallySelectedFilterValue(component.options);
  T? _draftValue;

  /// The current committed typed answer, or null when unanswered.
  T? get value => _value;

  @override
  bool get _isMultiple => false;

  @override
  T? readValue() => _value;

  @override
  String get controlKind => 'filter select';

  @override
  String? formatValue(Object? value) {
    if (value is T) return _filterLabelFor(component.options, value);
    return null;
  }

  @override
  void _openDraft() {
    _draftValue = _value;
  }

  @override
  void _commitDraft() {
    _value = _draftValue;
  }

  @override
  void _discardDraft() {
    _draftValue = null;
  }

  @override
  void _clearCommittedAnswer() {
    _value = null;
  }

  @override
  int _preferredHighlightIndex() {
    return component.options.indexWhere(
      (option) => option.value == _draftValue && !option.disabled,
    );
  }

  @override
  bool _draftContains(ChoiceOption<T> option) => option.value == _draftValue;

  @override
  void _activateHighlighted() {
    if (_highlightedIndex < 0 ||
        component.options[_highlightedIndex].disabled) {
      return;
    }
    _draftValue = component.options[_highlightedIndex].value;
    _closePicker(commit: true);
  }

  @override
  Component _buildClosedSummary(BuildContext context, TuiThemeData theme) {
    final value = _value;
    return Text(
      value == null
          ? 'No selection'
          : _filterLabelFor(component.options, value),
      style: TextStyle(
        color: value == null ? theme.outlineVariant : theme.onSurface,
      ),
    );
  }
}

/// A compact multiple-choice field with a type-ahead picker.
///
/// Enter opens an anchored picker owned by the field. In the picker, Space
/// toggles the highlighted result only while results are focused; Enter
/// confirms the draft and Escape discards it. Selected values are exposed in
/// user selection order as an immutable list, and `null` remains distinct
/// from an explicitly confirmed empty selection.
///
/// ### Basic usage (`label`, `options`)
///
/// ```dart
/// FilterMultiSelect(
///   label: 'regions',
///   options: const [
///     ChoiceOption(value: 'us-east-1', label: 'US East'),
///     ChoiceOption(value: 'eu-west-1', label: 'EU West'),
///   ],
/// )
/// ```
///
/// ### Seed selections (`initialValues`)
///
/// Values are exposed in first-selection order:
///
/// ```dart
/// FilterMultiSelect(
///   label: 'regions',
///   initialValues: const ['us-east-1'],
///   options: const [
///     ChoiceOption(value: 'us-east-1', label: 'US East'),
///     ChoiceOption(value: 'eu-west-1', label: 'EU West'),
///   ],
/// )
/// ```
///
/// ### Limit selections (`maxSelections`)
///
/// ```dart
/// FilterMultiSelect(
///   label: 'regions',
///   maxSelections: 2,
///   options: const [
///     ChoiceOption(value: 'us-east-1', label: 'US East'),
///     ChoiceOption(value: 'eu-west-1', label: 'EU West'),
///     ChoiceOption(value: 'ap-southeast-2', label: 'Asia Pacific'),
///   ],
/// )
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// FilterMultiSelect(
///   label: 'regions',
///   standaloneFocused: false,
///   options: const [
///     ChoiceOption(value: 'us-east-1', label: 'US East'),
///   ],
/// )
/// ```
class FilterMultiSelect<T> extends _FilterChoiceField<T> {
  FilterMultiSelect({
    super.key,
    required super.label,
    required List<ChoiceOption<T>> options,
    this.initialValues,
    int? maxSelections,
    super.explanation,
    super.standaloneFocused,
  }) : maxSelections = _checkedFilterMaxSelections(maxSelections),
       super(options: _checkedFilterOptions(options));

  /// Initial selected values in first-selection order.
  final List<T>? initialValues;

  /// Maximum selections accepted by the control's keyboard interaction.
  final int? maxSelections;

  @override
  State<FilterMultiSelect<T>> createState() => FilterMultiSelectState<T>();
}

/// Public state for [FilterMultiSelect].
class FilterMultiSelectState<T>
    extends _FilterChoiceState<T, FilterMultiSelect<T>> {
  late List<T>? _values = _initialFilterMultiValues(
    component.options,
    component.initialValues,
  );
  List<T>? _draftValues;
  String? _feedback;

  /// The current selected values in user selection order, or null when the
  /// control has not been meaningfully answered.
  List<T>? get values =>
      _values == null ? null : List<T>.unmodifiable(_values!);

  @override
  bool get _isMultiple => true;

  @override
  List<T>? readValue() => values;

  @override
  String get controlKind => 'filter multi select';

  @override
  String? get _pickerFeedback => _feedback;

  @override
  String? formatValue(Object? value) {
    if (value is! List) return null;
    return [
      for (final item in value)
        item is T
            ? (_filterLabelFor(component.options, item))
            : item.toString(),
    ].join(', ');
  }

  @override
  void _openDraft() {
    _draftValues = _values == null ? null : List<T>.of(_values!);
    _feedback = null;
  }

  @override
  void _commitDraft() {
    _values = _draftValues == null ? null : List<T>.of(_draftValues!);
  }

  @override
  void _discardDraft() {
    _draftValues = null;
    _feedback = null;
  }

  @override
  void _clearCommittedAnswer() {
    _values = null;
  }

  @override
  int _preferredHighlightIndex() {
    return component.options.indexWhere(
      (option) =>
          !option.disabled && (_draftValues?.contains(option.value) ?? false),
    );
  }

  @override
  bool _draftContains(ChoiceOption<T> option) {
    return _draftValues?.contains(option.value) ?? false;
  }

  @override
  void _activateHighlighted() {
    if (_highlightedIndex < 0 ||
        component.options[_highlightedIndex].disabled) {
      return;
    }
    final value = component.options[_highlightedIndex].value;
    final current = List<T>.of(_draftValues ?? const []);
    if (current.contains(value)) {
      current.remove(value);
      setState(() {
        _draftValues = current;
        _feedback = null;
      });
      return;
    }
    final maximum = component.maxSelections;
    if (maximum != null && current.length >= maximum) {
      setState(() {
        _feedback =
            'At most $maximum ${maximum == 1 ? 'selection' : 'selections'}.';
      });
      return;
    }
    current.add(value);
    setState(() {
      _draftValues = current;
      _feedback = null;
    });
  }

  @override
  Component _buildClosedSummary(BuildContext context, TuiThemeData theme) {
    final values = _values;
    final text = values == null
        ? 'No selections'
        : values.isEmpty
        ? 'None selected'
        : [
            for (final value in values)
              _filterLabelFor(component.options, value),
          ].join(', ');
    return Text(
      text,
      style: TextStyle(
        color: values == null || values.isEmpty
            ? theme.outlineVariant
            : theme.onSurface,
      ),
    );
  }
}

List<ChoiceOption<T>> _checkedFilterOptions<T>(List<ChoiceOption<T>> options) {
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

int? _checkedFilterMaxSelections(int? maxSelections) {
  if (maxSelections == null) return null;
  if (maxSelections < 0) {
    throw RangeError.value(
      maxSelections,
      'maxSelections',
      'Must not be negative',
    );
  }
  return maxSelections;
}

List<T>? _initialFilterMultiValues<T>(
  List<ChoiceOption<T>> options,
  List<T>? explicitInitialValues,
) {
  if (explicitInitialValues != null) {
    return _deduplicatedFilterValues(explicitInitialValues);
  }
  final flagged = [
    for (final option in options)
      if (option.initiallySelected) option.value,
  ];
  return flagged.isEmpty ? null : _deduplicatedFilterValues(flagged);
}

List<T> _deduplicatedFilterValues<T>(Iterable<T> values) {
  final result = <T>[];
  for (final value in values) {
    if (!result.contains(value)) result.add(value);
  }
  return result;
}

T? _initiallySelectedFilterValue<T>(List<ChoiceOption<T>> options) {
  for (final option in options) {
    if (option.initiallySelected) return option.value;
  }
  return null;
}

String _filterLabelFor<T>(List<ChoiceOption<T>> options, Object? value) {
  for (final option in options) {
    if (option.value == value) return option.label;
  }
  return value.toString();
}
