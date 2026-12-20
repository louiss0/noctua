import 'dart:math' as math;

// TerminalCanvas and RenderMouseRegion are render-object infrastructure not
// exported through Nocterm's public barrel.
// ignore_for_file: implementation_imports

import 'package:nocterm/nocterm.dart';
import 'package:nocterm/src/framework/terminal_canvas.dart';
import 'package:nocterm/src/rendering/mouse_region.dart';

import '../ascii/ascii_chrome.dart';
import '../core/field_shell.dart';
import '../core/form_controller.dart';
import '../core/form_field.dart';
import '../core/form_interaction.dart';

/// A typed option in a transfer field.
class TransferOption<T> {
  const TransferOption({
    required this.value,
    required this.label,
    this.description,
    this.transferable = true,
  });

  /// The typed answer value represented by this option.
  final T value;

  /// The visible option label.
  final String label;

  /// Optional explanatory text rendered with the label.
  final String? description;

  /// Whether this option can change list membership.
  final bool transferable;
}

const _transferVisibleRows = 5;
const _transferColumnUnitWidth = 26;

final class _TransferEditorModel<T> {
  _TransferEditorModel({
    required this.configuredLists,
    required this.answered,
    this.maxSelections,
  }) : listKeys = List<String>.unmodifiable(configuredLists.keys),
       options = List<TransferOption<T>>.unmodifiable([
         for (final entry in configuredLists.entries) ...entry.value,
       ]) {
    for (final entry in configuredLists.entries) {
      for (final option in entry.value) {
        initialListByValue[option.value] = entry.key;
        listByValue[option.value] = entry.key;
      }
      highlights[entry.key] = rowsFor(entry.key).isEmpty ? -1 : 0;
      scrolls[entry.key] = 0;
    }
  }

  final Map<String, List<TransferOption<T>>> configuredLists;
  final List<String> listKeys;
  final List<TransferOption<T>> options;
  final int? maxSelections;
  bool answered;
  final initialListByValue = <T, String>{};
  final listByValue = <T, String>{};
  final marks = <T>{};
  final pendingPayload = <T>[];
  final highlights = <String, int>{};
  final scrolls = <String, int>{};
  var activeListIndex = 0;
  var listViewportStart = 0;
  var targeting = false;
  var targetIndex = 0;
  String? feedback;

  _TransferEditorModel<T> copy() {
    final copy = _TransferEditorModel<T>(
      configuredLists: configuredLists,
      answered: answered,
      maxSelections: maxSelections,
    );
    copy.listByValue.addAll(listByValue);
    copy.marks.addAll(marks);
    copy.pendingPayload.addAll(pendingPayload);
    copy.highlights.addAll(highlights);
    copy.scrolls.addAll(scrolls);
    copy.activeListIndex = activeListIndex;
    copy.listViewportStart = listViewportStart;
    copy.targeting = targeting;
    copy.targetIndex = targetIndex;
    copy.feedback = feedback;
    return copy;
  }

  void replaceWith(_TransferEditorModel<T> other) {
    answered = other.answered;
    listByValue
      ..clear()
      ..addAll(other.listByValue);
    marks
      ..clear()
      ..addAll(other.marks);
    pendingPayload
      ..clear()
      ..addAll(other.pendingPayload);
    highlights
      ..clear()
      ..addAll(other.highlights);
    scrolls
      ..clear()
      ..addAll(other.scrolls);
    activeListIndex = other.activeListIndex;
    listViewportStart = other.listViewportStart;
    targeting = other.targeting;
    targetIndex = other.targetIndex;
    feedback = other.feedback;
  }

  int get listCount => listKeys.length;
  String get activeListKey => listKeys[activeListIndex];
  String get targetListKey => listKeys[targetIndex];

  List<TransferOption<T>> rowsFor(String listKey) => [
    for (final option in options)
      if (listByValue[option.value] == listKey) option,
  ];

  int countFor(String listKey) => rowsFor(listKey).length;

  int highlightFor(String listKey) {
    final rows = rowsFor(listKey);
    if (rows.isEmpty) return -1;
    return (highlights[listKey] ?? 0).clamp(0, rows.length - 1).toInt();
  }

  int get activeHighlight => highlightFor(activeListKey);

  TransferOption<T>? get highlightedOption {
    final rows = rowsFor(activeListKey);
    final highlight = activeHighlight;
    return highlight < 0 || highlight >= rows.length ? null : rows[highlight];
  }

  int scrollFor(String listKey) => scrolls[listKey] ?? 0;

  void scrollBy(String listKey, int delta, int visibleRows) {
    final maximum = math.max(0, rowsFor(listKey).length - visibleRows);
    scrolls[listKey] = (scrollFor(listKey) + delta).clamp(0, maximum).toInt();
  }

  void ensureActiveListVisible(int visibleColumns) {
    final columns = math.max(1, visibleColumns);
    if (activeListIndex < listViewportStart) {
      listViewportStart = activeListIndex;
    } else if (activeListIndex >= listViewportStart + columns) {
      listViewportStart = activeListIndex - columns + 1;
    }
    listViewportStart = listViewportStart
        .clamp(0, math.max(0, listCount - columns))
        .toInt();
  }

  void moveActiveList(int delta, int visibleColumns, int visibleRows) {
    if (listCount == 0) return;
    final next = (activeListIndex + delta) % listCount;
    activeListIndex = next < 0 ? next + listCount : next;
    ensureActiveListVisible(visibleColumns);
    ensureActiveHighlightVisible(visibleRows);
    feedback = null;
  }

  void highlightRow(String listKey, int rowIndex, int visibleRows) {
    activeListIndex = listKeys.indexOf(listKey);
    highlights[listKey] = rowIndex;
    ensureActiveHighlightVisible(visibleRows);
    feedback = null;
  }

  void ensureActiveHighlightVisible(int visibleRows) {
    final key = activeListKey;
    final highlight = activeHighlight;
    if (highlight < 0) return;
    final scroll = scrollFor(key);
    if (highlight < scroll) {
      scrolls[key] = highlight;
    } else if (highlight >= scroll + visibleRows) {
      scrolls[key] = highlight - visibleRows + 1;
    }
  }

  void moveHighlight(int delta, int visibleRows) {
    final rows = rowsFor(activeListKey);
    if (rows.isEmpty) {
      highlights[activeListKey] = -1;
      return;
    }
    final current = activeHighlight < 0 ? 0 : activeHighlight;
    final next = (current + delta) % rows.length;
    highlights[activeListKey] = next < 0 ? next + rows.length : next;
    ensureActiveHighlightVisible(visibleRows);
    feedback = null;
  }

  void highlightStart(int visibleRows) {
    highlights[activeListKey] = rowsFor(activeListKey).isEmpty ? -1 : 0;
    ensureActiveHighlightVisible(visibleRows);
    feedback = null;
  }

  void highlightEnd(int visibleRows) {
    final rows = rowsFor(activeListKey);
    highlights[activeListKey] = rows.isEmpty ? -1 : rows.length - 1;
    ensureActiveHighlightVisible(visibleRows);
    feedback = null;
  }

  void toggleMark() {
    final option = highlightedOption;
    if (option == null) return;
    if (!option.transferable) {
      feedback = 'This option cannot be transferred.';
      return;
    }
    if (!marks.remove(option.value)) marks.add(option.value);
    feedback = null;
  }

  void markAllActive() {
    for (final option in rowsFor(activeListKey)) {
      if (option.transferable) marks.add(option.value);
    }
    feedback = null;
  }

  void clearMarks() {
    marks.clear();
    feedback = null;
  }

  List<T> get orderedMarkedValues => [
    for (final option in options)
      if (marks.contains(option.value)) option.value,
  ];

  List<T> dragPayloadFor(TransferOption<T> row) {
    if (marks.contains(row.value) && orderedMarkedValues.isNotEmpty) {
      return orderedMarkedValues;
    }
    return [row.value];
  }

  List<T> get _livePayload {
    if (marks.isNotEmpty) return orderedMarkedValues;
    final option = highlightedOption;
    return option == null || !option.transferable ? const [] : [option.value];
  }

  List<T> get currentPayload =>
      targeting ? List<T>.unmodifiable(pendingPayload) : _livePayload;

  bool openTargetPicker() {
    final payload = _livePayload;
    if (payload.isEmpty) {
      final option = highlightedOption;
      feedback = option != null && !option.transferable
          ? 'This option cannot be transferred.'
          : 'Nothing to transfer.';
      return false;
    }
    pendingPayload
      ..clear()
      ..addAll(payload);
    targeting = true;
    targetIndex = listKeys.indexWhere((key) => key != activeListKey);
    if (targetIndex < 0) targetIndex = activeListIndex;
    feedback = null;
    return true;
  }

  void cancelTargetPicker() {
    targeting = false;
    pendingPayload.clear();
    feedback = null;
  }

  void moveTarget(int delta) {
    if (!targeting || listCount == 0) return;
    final next = (targetIndex + delta) % listCount;
    targetIndex = next < 0 ? next + listCount : next;
    feedback = null;
  }

  bool commitTargetAt(int index, int visibleRows) {
    if (!targeting || index < 0 || index >= listCount) return false;
    targetIndex = index;
    return commitTarget(visibleRows);
  }

  bool commitTarget(int visibleRows) {
    if (!targeting) return false;
    final success = transferValuesTo(
      currentPayload,
      targetListKey,
      visibleRows,
    );
    if (success) {
      targeting = false;
      pendingPayload.clear();
    }
    return success;
  }

  bool transferValuesTo(
    List<T> values,
    String destinationKey,
    int visibleRows,
  ) {
    if (!listKeys.contains(destinationKey)) return false;
    final uniqueValues = <T>[];
    for (final value in values) {
      if (!uniqueValues.contains(value)) uniqueValues.add(value);
    }
    if (uniqueValues.isEmpty) return false;
    for (final value in uniqueValues) {
      final option = optionFor(value);
      if (option == null) return false;
      if (!option.transferable) {
        feedback = 'This option cannot be transferred.';
        return false;
      }
    }
    final incoming = [
      for (final value in uniqueValues)
        if (listByValue[value] != destinationKey) value,
    ];
    if (incoming.isEmpty) {
      feedback = 'Already in $destinationKey.';
      return false;
    }
    final maximum = maxSelections;
    if (maximum != null &&
        countFor(destinationKey) + incoming.length > maximum) {
      final noun = maximum == 1 ? 'item' : 'items';
      feedback = 'At most $maximum $noun in each list.';
      return false;
    }
    for (final value in incoming) {
      listByValue[value] = destinationKey;
    }
    answered = true;
    marks.removeAll(uniqueValues);
    _normalizeAfterMembershipChange(visibleRows);
    feedback = null;
    return true;
  }

  TransferOption<T>? optionFor(T value) {
    for (final option in options) {
      if (option.value == value) return option;
    }
    return null;
  }

  void _normalizeAfterMembershipChange(int visibleRows) {
    for (final key in listKeys) {
      final rows = rowsFor(key);
      if (rows.isEmpty) {
        highlights[key] = -1;
        scrolls[key] = 0;
      } else {
        highlights[key] = (highlights[key] ?? 0)
            .clamp(0, rows.length - 1)
            .toInt();
        scrolls[key] = (scrolls[key] ?? 0)
            .clamp(0, math.max(0, rows.length - visibleRows))
            .toInt();
      }
    }
    ensureActiveHighlightVisible(visibleRows);
  }

  void reset() {
    answered = false;
    listByValue
      ..clear()
      ..addAll(initialListByValue);
    marks.clear();
    pendingPayload.clear();
    activeListIndex = 0;
    listViewportStart = 0;
    targeting = false;
    targetIndex = 0;
    for (final key in listKeys) {
      highlights[key] = rowsFor(key).isEmpty ? -1 : 0;
      scrolls[key] = 0;
    }
    feedback = null;
  }

  Map<String, List<T>>? get answer {
    if (!answered) return null;
    return Map<String, List<T>>.unmodifiable({
      for (final key in listKeys)
        key: List<T>.unmodifiable([
          for (final option in options)
            if (listByValue[option.value] == key) option.value,
        ]),
    });
  }
}

class _LocalMouseRegion extends SingleChildRenderObjectComponent {
  const _LocalMouseRegion({this.onHover, this.onExit, required super.child});

  final void Function(MouseEvent event, Offset localPosition)? onHover;
  final void Function(MouseEvent event)? onExit;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderLocalMouseRegion(localHover: onHover, localExit: onExit);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderLocalMouseRegion renderObject,
  ) {
    renderObject
      ..localHover = onHover
      ..localExit = onExit;
  }
}

class _RenderLocalMouseRegion extends RenderMouseRegion {
  _RenderLocalMouseRegion({required this.localHover, required this.localExit})
    : super(opaque: true) {
    super.onHover = _handleHover;
    super.onExit = _handleExit;
  }

  void Function(MouseEvent event, Offset localPosition)? localHover;
  void Function(MouseEvent event)? localExit;
  var _lastLocalPosition = Offset.zero;

  void _handleHover(MouseEvent event) =>
      localHover?.call(event, _lastLocalPosition);
  void _handleExit(MouseEvent event) => localExit?.call(event);

  @override
  bool hitTest(HitTestResult result, {required Offset position}) {
    final hit = super.hitTest(result, position: position);
    if (hit) _lastLocalPosition = position;
    return hit;
  }
}

class _HitTestPassthrough extends SingleChildRenderObjectComponent {
  const _HitTestPassthrough({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderHitTestPassthrough();
}

class _RenderHitTestPassthrough extends RenderObject
    with RenderObjectWithChildMixin<RenderObject> {
  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! BoxParentData) child.parentData = BoxParentData();
  }

  @override
  void performLayout() {
    if (child == null) {
      size = constraints.constrain(Size.zero);
    } else {
      child!.layout(constraints, parentUsesSize: true);
      size = child!.size;
    }
  }

  @override
  void paint(TerminalCanvas canvas, Offset offset) {
    super.paint(canvas, offset);
    if (child != null) {
      final data = child!.parentData as BoxParentData;
      child!.paint(canvas, offset + data.offset);
    }
  }

  @override
  bool hitTest(HitTestResult result, {required Offset position}) => false;
}

/// A keyboard-first multi-list transfer field.
///
/// Every configured option belongs to exactly one named list. Once answered,
/// the value is an immutable partition containing every configured list key,
/// including empty lists. Values use configured option order, never transfer
/// order. Enter opens a destination picker; dragging a marked row carries the
/// global batch, while dragging an unmarked row carries only that row.
class TransferField<T> extends StatefulFormField {
  TransferField({
    super.key,
    required super.label,
    required Map<String, List<TransferOption<T>>> lists,
    int? maxSelections,
    super.explanation,
    super.standaloneFocused,
  }) : lists = _checkedLists(lists),
       maxSelections = _checkedMaxSelections(maxSelections),
       _modal = false {
    _validateCapacities(this.lists, maxSelections);
  }

  /// Creates a transfer field that edits through a form-owned modal surface.
  factory TransferField.modal({
    Key? key,
    required String label,
    required Map<String, List<TransferOption<T>>> lists,
    int? maxSelections,
    bool standaloneFocused = true,
    String? explanation,
  }) {
    return TransferField<T>._modal(
      key: key,
      label: label,
      lists: lists,
      maxSelections: maxSelections,
      standaloneFocused: standaloneFocused,
      explanation: explanation,
    );
  }

  TransferField._modal({
    super.key,
    required super.label,
    required Map<String, List<TransferOption<T>>> lists,
    int? maxSelections,
    super.explanation,
    super.standaloneFocused,
  }) : lists = _checkedLists(lists),
       maxSelections = _checkedMaxSelections(maxSelections),
       _modal = true {
    _validateCapacities(this.lists, maxSelections);
  }

  /// The immutable configured partition. Key insertion order defines list order.
  final Map<String, List<TransferOption<T>>> lists;

  /// Maximum number of items accepted in any one list.
  final int? maxSelections;

  final bool _modal;

  @override
  State<TransferField<T>> createState() => TransferFieldState<T>();
}

/// Public state for [TransferField], exposing its current typed answer.
class TransferFieldState<T> extends FormFieldState<TransferField<T>> {
  static const _visibleRows = _transferVisibleRows;

  late final _TransferEditorModel<T> _model = _TransferEditorModel<T>(
    configuredLists: component.lists,
    answered: false,
    maxSelections: component.maxSelections,
  );
  late _TransferEditorModel<T> _draftModel;
  FormEditingSurfaceHost? _surfaceHost;
  var _surfaceOpen = false;
  var _modalVisibleRows = _transferVisibleRows;
  var _visibleColumnCount = 1;
  var _dragActive = false;
  var _dragValues = <T>[];
  var _dragLabel = '';
  var _dragX = 0.0;
  var _dragY = 0.0;
  String? _dragHoverList;

  /// The current partition answer, or null when unanswered.
  Map<String, List<T>>? get values => _model.answer;

  @override
  Map<String, List<T>>? readValue() => values;

  @override
  String get controlKind => 'transfer field';

  @override
  bool get capturesInput => _surfaceOpen;

  @override
  FormFieldHelp get fieldHelp {
    final lists = component.lists.keys.join(', ');
    final capacity = component.maxSelections == null
        ? ''
        : ' Each list holds at most ${component.maxSelections} options.';
    final answerState = _model.answered
        ? ' The answer is the current partition of every option across the '
              'lists, in configured option order.'
        : ' The answer is null (unanswered) until meaningful interaction, '
              'even when an initial membership is configured.';
    final base =
        'Partitions every configured option across named lists ($lists); '
        'transferring changes list membership only, not order, and '
        'untransferable options cannot move.$capacity$answerState Ctrl+U '
        'resets membership to the configured partition and returns the '
        'answer to unanswered.';
    return composeFieldHelp(
      explanation: component._modal
          ? '$base Editing happens in a modal draft: changes commit only '
                'through Done, and Cancel or Escape discards them.'
          : base,
      applicationExplanation: component.explanation,
      keys: _transferKeyHelp(),
    );
  }

  List<FormKeyHelp> _transferKeyHelp() {
    if (!component._modal) {
      return _inlineTransferKeyHelp(_model);
    }
    if (_surfaceOpen) {
      return [
        ..._inlineTransferKeyHelp(_draftModel),
        ..._closedModalTransferKeys(),
      ];
    }
    return _closedModalTransferKeys();
  }

  List<FormKeyHelp> _closedModalTransferKeys() => const [
    FormKeyHelp(key: 'Enter', description: 'Open the modal editor'),
    FormKeyHelp(key: 'Ctrl+U', description: 'Reset the answer'),
  ];

  List<FormKeyHelp> _inlineTransferKeyHelp(_TransferEditorModel<T> model) {
    if (model.targeting) {
      return const [
        FormKeyHelp(key: 'Up/Down', description: 'Move the target highlight'),
        FormKeyHelp(key: 'Enter', description: 'Confirm the destination list'),
        FormKeyHelp(key: 'Escape', description: 'Cancel the target picker'),
      ];
    }
    final prefix = component._modal
        ? 'Done (commits the modal draft)'
        : 'Choose a destination for the batch or row';
    return [
      if (model.marks.isNotEmpty) ...[
        const FormKeyHelp(
          key: 'Enter',
          description: 'Transfer the marked options to a destination',
        ),
        const FormKeyHelp(key: 'C', description: 'Clear the global batch'),
      ],
      const FormKeyHelp(
        key: 'Space',
        description: 'Mark or unmark the highlighted option',
      ),
      FormKeyHelp(key: 'Enter', description: prefix),
      const FormKeyHelp(
        key: 'Arrow keys',
        description: 'Move the highlight or switch lists',
      ),
      const FormKeyHelp(
        key: 'A',
        description: 'Mark transferable options in the active list',
      ),
      const FormKeyHelp(
        key: 'Home/End',
        description: 'Jump to the first or last option',
      ),
      const FormKeyHelp(
        key: 'PageUp/PageDown',
        description: 'Move through a longer list',
      ),
      const FormKeyHelp(key: 'Ctrl+U', description: 'Reset the answer'),
      if (component._modal)
        const FormKeyHelp(key: 'Escape', description: 'Cancel the modal draft'),
    ];
  }

  @override
  String? formatValue(Object? value) {
    if (value is! Map) return null;
    return [
      for (final key in component.lists.keys)
        '$key: ${_formatPartitionValues(value[key])}',
    ].join('; ');
  }

  String _formatPartitionValues(Object? rawValues) {
    if (rawValues is! Iterable) return '(empty)';
    final labels = [
      for (final item in rawValues)
        item is T ? _labelFor(item) : item.toString(),
    ];
    return labels.isEmpty ? '(empty)' : labels.join(', ');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _surfaceHost = FormEditingSurfaceScope.maybeOf(context);
    if (component._modal && _surfaceHost == null) {
      throw StateError(
        'TransferField.modal requires a form-owned modal editing surface. '
        'Mount it inside a Noctua form, or use TransferField for inline editing.',
      );
    }
  }

  @override
  void dispose() {
    if (_surfaceOpen) _surfaceHost?.hide(this);
    super.dispose();
  }

  String _labelFor(T value) {
    for (final options in component.lists.values) {
      for (final option in options) {
        if (option.value == value) return option.label;
      }
    }
    return value.toString();
  }

  void _mutateEditor(void Function() action) {
    setState(action);
    if (_surfaceOpen) _surfaceHost?.refresh(this);
  }

  int get _editorVisibleRows => _surfaceOpen ? _modalVisibleRows : _visibleRows;

  bool _handleEditorKey(KeyboardEvent event, _TransferEditorModel<T> model) {
    if (event.matches(LogicalKey.keyU, ctrl: true)) {
      _clearDragState();
      _mutateEditor(model.reset);
      return true;
    }
    if (model.targeting) {
      if (event.logicalKey == LogicalKey.escape) {
        _mutateEditor(model.cancelTargetPicker);
      } else if (event.logicalKey == LogicalKey.arrowUp) {
        _mutateEditor(() => model.moveTarget(-1));
      } else if (event.logicalKey == LogicalKey.arrowDown) {
        _mutateEditor(() => model.moveTarget(1));
      } else if (event.logicalKey == LogicalKey.enter) {
        _mutateEditor(() => model.commitTarget(_editorVisibleRows));
      }
      return true;
    }
    if (event.logicalKey == LogicalKey.arrowUp) {
      _mutateEditor(() => model.moveHighlight(-1, _editorVisibleRows));
      return true;
    }
    if (event.logicalKey == LogicalKey.arrowDown) {
      _mutateEditor(() => model.moveHighlight(1, _editorVisibleRows));
      return true;
    }
    if (event.logicalKey == LogicalKey.arrowLeft ||
        event.logicalKey == LogicalKey.arrowRight) {
      final delta = event.logicalKey == LogicalKey.arrowLeft ? -1 : 1;
      _mutateEditor(
        () => model.moveActiveList(
          delta,
          _visibleColumnCount,
          _editorVisibleRows,
        ),
      );
      return true;
    }
    if (event.logicalKey == LogicalKey.home) {
      _mutateEditor(() => model.highlightStart(_editorVisibleRows));
      return true;
    }
    if (event.logicalKey == LogicalKey.end) {
      _mutateEditor(() => model.highlightEnd(_editorVisibleRows));
      return true;
    }
    if (event.logicalKey == LogicalKey.pageUp) {
      _mutateEditor(
        () => model.moveHighlight(-_editorVisibleRows, _editorVisibleRows),
      );
      return true;
    }
    if (event.logicalKey == LogicalKey.pageDown) {
      _mutateEditor(
        () => model.moveHighlight(_editorVisibleRows, _editorVisibleRows),
      );
      return true;
    }
    if (event.logicalKey == LogicalKey.space) {
      _mutateEditor(model.toggleMark);
      return true;
    }
    if (event.logicalKey == LogicalKey.enter) {
      _mutateEditor(model.openTargetPicker);
      return true;
    }
    if (event.logicalKey == LogicalKey.keyA &&
        !event.modifiers.hasAnyModifier) {
      _mutateEditor(model.markAllActive);
      return true;
    }
    if (event.logicalKey == LogicalKey.keyC &&
        !event.modifiers.hasAnyModifier) {
      _mutateEditor(model.clearMarks);
      return true;
    }
    return false;
  }

  bool _handleKey(KeyboardEvent event) {
    if (!component._modal) return _handleEditorKey(event, _model);
    if (_surfaceOpen) return true;
    if (event.logicalKey == LogicalKey.enter) {
      _openModal();
      return true;
    }
    if (event.matches(LogicalKey.keyU, ctrl: true)) {
      setState(_model.reset);
      return true;
    }
    return false;
  }

  void _openModal() {
    final host = _surfaceHost;
    if (host == null) {
      throw StateError(
        'TransferField.modal requires a form-owned modal editing surface. '
        'Mount it inside a Noctua form, or use TransferField for inline editing.',
      );
    }
    setState(() {
      _draftModel = _model.copy();
      _surfaceOpen = true;
    });
    final shown = host.show(
      owner: this,
      builder: _buildModalSurface,
      handleKey: _handleModalKey,
    );
    if (!shown) setState(() => _surfaceOpen = false);
  }

  bool _handleModalKey(KeyboardEvent event) {
    if (!_surfaceOpen) return false;
    if (_draftModel.targeting) return _handleEditorKey(event, _draftModel);
    if (event.logicalKey == LogicalKey.escape) {
      _closeModal(commit: false);
      return true;
    }
    if (event.logicalKey == LogicalKey.keyD &&
        !event.modifiers.hasAnyModifier) {
      _closeModal(commit: true);
      return true;
    }
    return _handleEditorKey(event, _draftModel);
  }

  void _closeModal({required bool commit}) {
    if (!_surfaceOpen) return;
    final draft = _draftModel;
    _clearDragState();
    _surfaceHost?.hide(this);
    setState(() {
      if (commit) _model.replaceWith(draft);
      _surfaceOpen = false;
    });
  }

  Component _buildModalSurface(BuildContext context) {
    final theme = TuiTheme.of(context);
    final separator = AsciiChrome.generatedText(
      context,
      compatibility: ' — ',
      ascii: ' - ',
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.hasBoundedHeight
            ? constraints.maxHeight.floor()
            : 24;
        final visibleRows = math.max(
          1,
          height - (_draftModel.targeting ? 15 : 10),
        );
        _modalVisibleRows = visibleRows;
        return Container(
          color: theme.background,
          padding: const EdgeInsets.all(1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${component.label}$separator modal editing surface',
                style: TextStyle(
                  color: theme.primary,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                'Space marks; Enter picks a destination; drag drops visibly.',
                style: TextStyle(color: theme.outline),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 1),
              Expanded(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: _editorView(
                    context,
                    _draftModel,
                    visibleRows: visibleRows,
                  ),
                ),
              ),
              const SizedBox(height: 1),
              Row(
                children: [
                  GestureDetector(
                    onTap: () => _closeModal(commit: true),
                    child: Text(
                      AsciiChrome.actionLabel(context, 'Done'),
                      style: TextStyle(
                        color: theme.onPrimary,
                        backgroundColor: theme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  GestureDetector(
                    onTap: () => _closeModal(commit: false),
                    child: Text(
                      AsciiChrome.actionLabel(context, 'Cancel'),
                      style: TextStyle(color: theme.error),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _beginDrag(
    _TransferEditorModel<T> model,
    String listKey,
    TransferOption<T> row,
  ) {
    if (!row.transferable || _dragActive) return;
    final payload = model.dragPayloadFor(row);
    _mutateEditor(() {
      _dragActive = true;
      _dragValues = payload;
      _dragLabel = row.label;
      _dragHoverList = listKey;
    });
  }

  void _updateDragHover(String listKey) {
    if (!_dragActive || _dragHoverList == listKey) return;
    _mutateEditor(() => _dragHoverList = listKey);
  }

  void _updateDragPointer(Offset localPosition) {
    if (!_dragActive ||
        (_dragX == localPosition.dx && _dragY == localPosition.dy)) {
      return;
    }
    _mutateEditor(() {
      _dragX = localPosition.dx;
      _dragY = localPosition.dy;
    });
  }

  void _dropDrag(
    _TransferEditorModel<T> model,
    String destinationKey,
    int visibleRows,
  ) {
    if (!_dragActive) return;
    final payload = List<T>.of(_dragValues);
    _mutateEditor(() {
      final hasIncoming = payload.any(
        (value) => model.listByValue[value] != destinationKey,
      );
      if (hasIncoming) {
        model.transferValuesTo(payload, destinationKey, visibleRows);
      }
      _clearDragState();
    });
  }

  void _cancelDrag() {
    if (!_dragActive) return;
    _mutateEditor(_clearDragState);
  }

  void _clearDragState() {
    _dragActive = false;
    _dragValues = <T>[];
    _dragLabel = '';
    _dragHoverList = null;
  }

  void _tapRow(
    _TransferEditorModel<T> model,
    String listKey,
    int rowIndex,
    int visibleRows,
  ) {
    _mutateEditor(() {
      model.highlightRow(listKey, rowIndex, visibleRows);
    });
  }

  void _doubleTapRow(
    _TransferEditorModel<T> model,
    String listKey,
    int rowIndex,
    int visibleRows,
  ) {
    _mutateEditor(() {
      model.highlightRow(listKey, rowIndex, visibleRows);
      model.openTargetPicker();
    });
  }

  Component _targetPicker(
    BuildContext context,
    _TransferEditorModel<T> model,
    int visibleRows,
  ) {
    final theme = TuiTheme.of(context);
    final visibleTargets = math.min(4, model.listCount);
    final maximumStart = math.max(0, model.listCount - visibleTargets);
    final start = (model.targetIndex - 1).clamp(0, maximumStart).toInt();
    final end = math.min(model.listCount, start + visibleTargets);
    final payloadCount = model.currentPayload.length;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 1),
      decoration: BoxDecoration(
        border: BoxBorder.all(color: theme.primary),
        title: BorderTitle(
          text: 'Move $payloadCount ${payloadCount == 1 ? 'item' : 'items'} to',
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var index = start; index < end; index++)
            GestureDetector(
              onTap: () =>
                  _mutateEditor(() => model.commitTargetAt(index, visibleRows)),
              child: Text(
                '${index == model.targetIndex ? AsciiChrome.focusMarker(context) : ' '} '
                '${model.listKeys[index]} (${model.countFor(model.listKeys[index])})',
                style: TextStyle(
                  color: index == model.targetIndex
                      ? theme.primary
                      : theme.onSurface,
                  fontWeight: index == model.targetIndex
                      ? FontWeight.bold
                      : null,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }

  Component _listPane(
    BuildContext context,
    _TransferEditorModel<T> model,
    int listIndex,
    int visibleRows,
  ) {
    final theme = TuiTheme.of(context);
    final ascii = AsciiChrome.maybeOf(context);
    final listKey = model.listKeys[listIndex];
    final rows = model.rowsFor(listKey);
    final active = model.activeListIndex == listIndex;
    final dropTarget = _dragActive && _dragHoverList == listKey;
    final highlight = active ? model.activeHighlight : -1;
    final maxStart = math.max(0, rows.length - visibleRows);
    final start = model.scrollFor(listKey).clamp(0, maxStart).toInt();
    final separator = AsciiChrome.generatedText(
      context,
      compatibility: ' — ',
      ascii: ' - ',
    );
    final rowChildren = <Component>[];
    for (var slot = 0; slot < visibleRows; slot++) {
      final rowIndex = start + slot;
      if (rowIndex >= rows.length) {
        rowChildren.add(
          Text(
            slot == 0 && rows.isEmpty ? '(empty)' : ' ',
            style: TextStyle(color: theme.outlineVariant),
          ),
        );
        continue;
      }
      final row = rows[rowIndex];
      final rowText =
          '${rowIndex == highlight ? AsciiChrome.focusMarker(context) : ' '} '
          '${model.marks.contains(row.value) ? '[*]' : '[ ]'} '
          '${row.label}'
          '${row.description == null ? '' : '$separator${row.description}'}'
          '${row.transferable ? '' : '$separator(locked)'}';
      rowChildren.add(
        MouseRegion(
          onHover: (event) {
            if (event.button == MouseButton.left && event.pressed) {
              _beginDrag(model, listKey, row);
            }
          },
          child: GestureDetector(
            onTap: () => _tapRow(model, listKey, rowIndex, visibleRows),
            onDoubleTap: () =>
                _doubleTapRow(model, listKey, rowIndex, visibleRows),
            child: Text(
              rowText,
              style: TextStyle(
                color: !row.transferable
                    ? theme.outlineVariant
                    : rowIndex == highlight
                    ? theme.primary
                    : theme.onSurface,
                fontWeight: rowIndex == highlight ? FontWeight.bold : null,
                decoration: _dragActive && _dragValues.contains(row.value)
                    ? TextDecoration.underline
                    : null,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      );
    }
    final title = '$listKey (${rows.length})';
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: rowChildren,
    );
    final framed = ascii == null
        ? Container(
            height: (visibleRows + 2).toDouble(),
            padding: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              border: BoxBorder.all(
                color: dropTarget
                    ? theme.secondary
                    : active && isFocused
                    ? theme.primary
                    : theme.outlineVariant,
              ),
              title: BorderTitle(text: title),
            ),
            child: content,
          )
        : ascii.controlFrame(
            focused: dropTarget || (active && isFocused),
            height: (visibleRows + 2).toDouble(),
            padding: const EdgeInsets.symmetric(horizontal: 1),
            title: title,
            child: content,
          );
    return MouseRegion(
      onHover: (event) {
        if (event.button == MouseButton.wheelUp) {
          _mutateEditor(() => model.scrollBy(listKey, -1, visibleRows));
        } else if (event.button == MouseButton.wheelDown) {
          _mutateEditor(() => model.scrollBy(listKey, 1, visibleRows));
        } else if (event.button == MouseButton.left) {
          if (event.pressed) {
            _updateDragHover(listKey);
          } else {
            _dropDrag(model, listKey, visibleRows);
          }
        }
      },
      child: framed,
    );
  }

  Component _dragGhost(BuildContext context) {
    final theme = TuiTheme.of(context);
    final text = _dragValues.length == 1
        ? _dragLabel
        : '${_dragValues.length} items';
    return _HitTestPassthrough(
      child: Container(
        color: theme.primary,
        padding: const EdgeInsets.symmetric(horizontal: 1),
        child: Text(
          text,
          style: TextStyle(color: theme.onPrimary, fontWeight: FontWeight.bold),
          maxLines: 1,
        ),
      ),
    );
  }

  Component _editorView(
    BuildContext context,
    _TransferEditorModel<T> model, {
    int visibleRows = _transferVisibleRows,
  }) {
    return _LocalMouseRegion(
      onExit: (_) => _cancelDrag(),
      onHover: (event, localPosition) {
        if (event.button != MouseButton.left) return;
        if (event.pressed || event.isPrimaryButtonDown) {
          _updateDragPointer(localPosition);
        } else {
          _cancelDrag();
        }
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.hasBoundedWidth
              ? constraints.maxWidth
              : 80.0;
          final fittedColumns = math.max(
            1,
            ((width + 2) / _transferColumnUnitWidth).floor(),
          );
          final visibleColumns = math.min(model.listCount, fittedColumns);
          _visibleColumnCount = visibleColumns;
          model.ensureActiveListVisible(visibleColumns);
          final start = model.listViewportStart
              .clamp(0, math.max(0, model.listCount - 1))
              .toInt();
          final end = math.min(model.listCount, start + visibleColumns);
          final theme = TuiTheme.of(context);
          final content = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var index = start; index < end; index++) ...[
                    if (index > start) const SizedBox(width: 2),
                    Expanded(
                      child: _listPane(context, model, index, visibleRows),
                    ),
                  ],
                ],
              ),
              if (end < model.listCount || start > 0)
                Text(
                  'Lists ${start + 1}-$end of ${model.listCount}',
                  style: TextStyle(color: theme.outline),
                  maxLines: 1,
                ),
              if (model.targeting) ...[
                const SizedBox(height: 1),
                SizedBox(
                  width: width,
                  child: _targetPicker(context, model, visibleRows),
                ),
              ],
              if (model.feedback != null)
                Text(model.feedback!, style: TextStyle(color: theme.error)),
            ],
          );
          final stack = Stack(
            children: [
              if (constraints.hasBoundedWidth)
                SizedBox(width: constraints.maxWidth, child: content)
              else
                content,
              if (_dragActive)
                Positioned(
                  left: _dragX,
                  top: _dragY,
                  child: _dragGhost(context),
                ),
            ],
          );
          return constraints.hasBoundedWidth
              ? SizedBox(width: constraints.maxWidth, child: stack)
              : stack;
        },
      ),
    );
  }

  Component _closedModalControl(BuildContext context) {
    final theme = TuiTheme.of(context);
    final nonEmptyLists = [
      for (final key in component.lists.keys)
        if (_model.countFor(key) > 0) key,
    ];
    final total = component.lists.values.fold<int>(
      0,
      (sum, options) => sum + options.length,
    );
    final preview = nonEmptyLists
        .take(2)
        .map((key) => '$key ${_model.countFor(key)}')
        .join(', ');
    final summary =
        '$total items in ${nonEmptyLists.length}/${component.lists.length} lists'
        '${preview.isEmpty ? '' : ': $preview'}'
        '${nonEmptyLists.length > 2 ? ', …' : ''}';
    return GestureDetector(
      onTap: _openModal,
      child: Row(
        children: [
          Expanded(
            child: Text(
              summary,
              style: TextStyle(color: theme.onSurface),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 2),
          Text(
            AsciiChrome.actionLabel(context, 'Edit'),
            style: TextStyle(
              color: isFocused ? theme.onPrimary : theme.primary,
              backgroundColor: isFocused ? theme.primary : null,
              fontWeight: isFocused ? FontWeight.bold : null,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Component build(BuildContext context) {
    final control = component._modal
        ? _closedModalControl(context)
        : _editorView(context, _model);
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

Map<String, List<TransferOption<T>>> _checkedLists<T>(
  Map<String, List<TransferOption<T>>> lists,
) {
  if (lists.isEmpty) {
    throw ArgumentError.value(
      lists,
      'lists',
      'At least one transfer list is required',
    );
  }
  final result = <String, List<TransferOption<T>>>{};
  final seenValues = <T>{};
  for (final entry in lists.entries) {
    if (entry.key.trim().isEmpty) {
      throw ArgumentError.value(
        entry.key,
        'lists',
        'Transfer list keys must not be blank',
      );
    }
    for (final option in entry.value) {
      if (!seenValues.add(option.value)) {
        throw ArgumentError.value(
          option.value,
          'lists',
          'Duplicate transfer option value',
        );
      }
    }
    result[entry.key] = List<TransferOption<T>>.unmodifiable(entry.value);
  }
  return Map<String, List<TransferOption<T>>>.unmodifiable(result);
}

int? _checkedMaxSelections(int? maxSelections) {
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

void _validateCapacities<T>(
  Map<String, List<TransferOption<T>>> lists,
  int? maxSelections,
) {
  if (maxSelections == null) return;
  for (final entry in lists.entries) {
    if (entry.value.length > maxSelections) {
      throw ArgumentError.value(
        entry.key,
        'lists',
        'Initial list membership exceeds maxSelections',
      );
    }
  }
}
