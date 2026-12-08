import 'package:nocterm/nocterm.dart';

import '../core/form_action.dart';
import '../core/form_controller.dart';
import '../core/form_field.dart';
import '../core/form_help_hint.dart';
import '../core/form_interaction.dart';
import '../core/form_layout.dart';
import '../core/form_scope.dart';
import 'field_set.dart';

/// The horizontal extent of a [PaginatedForm] within the available width.
typedef PaginatedFormWidth = FormWidth;

/// The fixed arrangement of a [PaginatedForm]'s header, field set body,
/// progress metadata, and pagination actions.
///
/// A structural theme selects layout only; it carries no color palette or
/// color-theme selection. Colors come from the ambient [TuiThemeData].
enum PaginatedFormStructureTheme implements FormStructureTheme {
  /// A contained panel: rounded border, header, divided body, and a
  /// right-aligned action row.
  cardShell,

  /// The lowest-emphasis treatment: rules and text on the unpainted canvas.
  minimal,

  /// Field set content on the canvas with progress metadata in a side
  /// panel.
  summaryAside,

  /// Step nodes above the body with a bottom action toolbar band.
  stepperHeader,

  /// A dialog-like frame: surface fill, primary border, and centered
  /// actions.
  modalFrame,

  /// Filled primary and surface bands above and below a canvas body.
  inverseBands,
}

/// One fixed field set of a [PaginatedForm].
///
/// Retained for source compatibility; use [FieldSet] directly.
@Deprecated('Use FieldSet instead')
class FormPage extends FieldSet {
  const FormPage({required String title, required super.children, super.layout})
    : super(name: title);

  /// The visible field set name.
  String get title => name;
}

/// A form that presents a fixed sequence of field sets one at a time.
///
/// Every field set stays mounted for the form's whole lifetime so
/// component state survives field set changes. Inactive field sets are
/// zero-sized and clipped: invisible, unfocusable, and unreachable during
/// traversal, while their values remain part of the form's aggregate
/// state. Back moves one field set backward and is unavailable on the
/// first field set; Next moves one field set forward; Submit is
/// available on the final field set and emits values from every field
/// set, including field sets the user never visited. Field set changes
/// never validate, clear, emit, or transform values.
///
/// ### Basic usage
///
/// ```dart
/// PaginatedForm(
///   onSubmit: (values) => print(values),
///   fieldSets: const [
///     FieldSet(
///       name: 'Account',
///       children: [TextInput(label: 'username')],
///     ),
///     FieldSet(
///       name: 'Contact',
///       children: [EmailInput(label: 'email')],
///     ),
///   ],
/// );
/// ```
///
/// ### Custom navigation and submit labels (`backLabel`, `nextLabel`, `submitLabel`)
///
/// [backLabel], [nextLabel], and [submitLabel] work together to customize the
/// form's step actions:
///
/// ```dart
/// PaginatedForm(
///   backLabel: 'Previous',
///   nextLabel: 'Continue',
///   submitLabel: 'Finish setup',
///   onSubmit: (values) => print(values),
///   fieldSets: const [
///     FieldSet(name: 'Step 1', children: [TextInput(label: 'org')]),
///     FieldSet(name: 'Step 2', children: [CheckboxField(label: 'agree')]),
///   ],
/// );
/// ```
///
/// ### Layout and horizontal extent (`structureTheme`, `width`)
///
/// [structureTheme] chooses how the header, field set body, progress
/// metadata, and actions are arranged (without setting colors), while
/// [width] controls how much of the terminal width the centered form
/// occupies. Each [FieldSet] may override both for its own step:
///
/// ```dart
/// PaginatedForm(
///   structureTheme: PaginatedFormStructureTheme.cardShell,
///   width: PaginatedFormWidth.wide,
///   onSubmit: (values) => print(values),
///   fieldSets: const [
///     FieldSet(name: 'Basics', children: [TextInput(label: 'name')]),
///     FieldSet(name: 'Confirm', children: [YesNoField(label: 'deploy')]),
///   ],
/// );
/// ```
///
/// ### External coordination (`controller`)
///
/// Pass an externally owned [FormController] via [controller] to inspect the
/// active field set or read live field answers across field sets (for
/// example, to render a review step):
///
/// ```dart
/// final controller = FormController();
///
/// PaginatedForm(
///   controller: controller,
///   onSubmit: (values) => print(values),
///   fieldSets: const [
///     FieldSet(name: 'Profile', children: [TextInput(label: 'name')]),
///     FieldSet(name: 'Review', children: [FormNote('Ready to submit.')]),
///   ],
/// );
/// ```
class PaginatedForm extends StatefulComponent {
  const PaginatedForm({
    super.key,
    List<FieldSet>? fieldSets,
    @Deprecated('Use fieldSets')
    // ignore: deprecated_member_use
    List<FormPage>? pages,
    required this.onSubmit,
    this.submitLabel = 'Submit',
    this.backLabel = '< Back',
    this.nextLabel = 'Next >',
    this.controller,
    this.width = PaginatedFormWidth.full,
    this.structureTheme = PaginatedFormStructureTheme.minimal,
    this.layout = const FormLayout(),
    this.navigationChord = const FormKeyChord.ctrl(LogicalKey.keyX),
    this.vimNavigation = false,
    this.leadingHelpSections = const [],
    this.trailingHelpSections = const [],
    this.fieldHelpHints = const {},
  }) : fieldSets = fieldSets ?? pages ?? const [],
       assert(
         fieldSets == null || pages == null,
         'Provide either fieldSets or pages, not both',
       );

  /// The fixed field set sequence in presentation order.
  final List<FieldSet> fieldSets;

  /// The fixed field set sequence; retained for source compatibility.
  @Deprecated('Use fieldSets instead')
  List<FieldSet> get pages => fieldSets;

  /// Called with the fixed label-keyed submission map when Submit is
  /// activated on the final field set.
  final void Function(Map<String, Object?> values) onSubmit;

  /// The visible label of the submit action.
  final String submitLabel;

  /// The visible label of the back action.
  final String backLabel;

  /// The visible label of the next action.
  final String nextLabel;

  /// An externally owned controller. When omitted the form creates and
  /// owns one.
  final FormController? controller;

  /// The horizontal extent of the form within the available width.
  final PaginatedFormWidth width;

  /// The structural arrangement of the form's header, field set body,
  /// progress metadata, and pagination actions.
  final PaginatedFormStructureTheme structureTheme;

  /// Form-level body layout default and shell action alignment.
  final FormLayout layout;

  /// Navigation-mode activation chord, or null to disable modal navigation.
  final FormKeyChord? navigationChord;

  /// Whether Vim aliases are active in navigation mode.
  final bool vimNavigation;

  /// Host-provided help sections inserted before generated help.
  final List<FormHelpSection> leadingHelpSections;

  /// Host-provided help sections appended after generated help.
  final List<FormHelpSection> trailingHelpSections;

  /// Additional host-provided hint lines keyed by field label.
  final Map<String, List<String>> fieldHelpHints;

  @override
  State<PaginatedForm> createState() => _PaginatedFormState();
}

class _PaginatedFormState extends State<PaginatedForm> {
  late final FormController _controller =
      component.controller ?? FormController();

  var _fieldSetIndex = 0;
  var _elementActive = true;
  late final List<String> _names;

  FieldSet get _activeSet => component.fieldSets[_fieldSetIndex];

  @override
  void activate() {
    super.activate();
    _elementActive = true;
  }

  @override
  void deactivate() {
    _elementActive = false;
    super.deactivate();
  }

  @override
  void initState() {
    super.initState();
    final fieldSets = component.fieldSets;
    if (fieldSets.isEmpty) {
      throw ArgumentError.value(
        fieldSets,
        'fieldSets',
        'PaginatedForm requires at least one field set',
      );
    }
    _names = validateFieldSetNames(fieldSets, 'PaginatedForm');
    for (final fieldSet in fieldSets) {
      if (fieldSet.structureTheme is! PaginatedFormStructureTheme?) {
        throw ArgumentError.value(
          fieldSet.structureTheme,
          'structureTheme',
          'PaginatedForm field set "${fieldSet.name}" uses a structure '
              'theme outside the PaginatedFormStructureTheme family',
        );
      }
    }
    validateUniqueFormFieldLabels([
      for (final fieldSet in fieldSets) ...fieldSet.children,
    ]);
    _fieldSetIndex = _controller.activeFieldSetIndex.clamp(
      0,
      fieldSets.length - 1,
    );
    _controller.addListener(_handleControllerChange);
  }

  @override
  void dispose() {
    _controller.removeListener(_handleControllerChange);
    super.dispose();
  }

  void _handleControllerChange() {
    final nextSet = _controller.activeFieldSetIndex.clamp(
      0,
      component.fieldSets.length - 1,
    );
    if (nextSet != _fieldSetIndex && mounted && _elementActive) {
      setState(() => _fieldSetIndex = nextSet);
    }
  }

  bool get _isFirstPage => _fieldSetIndex == 0;
  bool get _isLastPage => _fieldSetIndex == component.fieldSets.length - 1;

  String get _pageHeader =>
      'Step ${_fieldSetIndex + 1}/${component.fieldSets.length}: '
      '${_names[_fieldSetIndex]}';

  String get _progressText {
    final filled = '█' * (_fieldSetIndex + 1);
    final empty = '░' * (component.fieldSets.length - _fieldSetIndex - 1);
    return '$filled$empty ${_fieldSetIndex + 1}/${component.fieldSets.length}';
  }

  void _goToPage(int index) {
    setState(() {
      _fieldSetIndex = index.clamp(0, component.fieldSets.length - 1);
    });
    _controller.setActiveFieldSet(_fieldSetIndex);
  }

  bool _navigateStructural(int delta) {
    final target = _fieldSetIndex + delta;
    if (target >= 0 &&
        target < component.fieldSets.length &&
        target != _fieldSetIndex) {
      _goToPage(target);
    }
    return true;
  }

  void _submit() {
    component.onSubmit(_controller.snapshot());
  }

  bool _handleRootKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.tab) {
      _controller.moveFocus(event.isShiftPressed ? -1 : 1);
      return true;
    }
    return false;
  }

  @override
  Component build(BuildContext context) {
    return FormSubmitScope(
      submit: _submit,
      child: FormScope(
        controller: _controller,
        child: FormStructureScope(
          describe: () => FormStructureDescription(
            kind: FormStructureKind.paginated,
            fieldSetNames: List.unmodifiable(_names),
            activeFieldSetIndex: _fieldSetIndex,
          ),
          navigateStructural: _navigateStructural,
          child: FormInteractionShell(
            controller: _controller,
            navigationChord: component.navigationChord,
            vimNavigation: component.vimNavigation,
            leadingHelpSections: component.leadingHelpSections,
            trailingHelpSections: component.trailingHelpSections,
            fieldHelpHints: component.fieldHelpHints,
            child: Focusable(
              focused: true,
              onKeyEvent: _handleRootKey,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final theme = TuiTheme.of(context);
                  final boundedHeight = constraints.maxHeight.isFinite;
                  final width = _activeSet.width ?? component.width;
                  final formWidth = width.resolve(constraints.maxWidth);
                  return Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      width: formWidth,
                      height: boundedHeight ? constraints.maxHeight : null,
                      child: _buildStructure(
                        theme,
                        width: formWidth,
                        boundedHeight: boundedHeight,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Component _buildStructure(
    TuiThemeData theme, {
    required double width,
    required bool boundedHeight,
  }) {
    return switch (_activeSet.structureTheme as PaginatedFormStructureTheme? ??
        component.structureTheme) {
      PaginatedFormStructureTheme.cardShell => _cardShell(theme, boundedHeight),
      PaginatedFormStructureTheme.minimal => _minimal(theme, boundedHeight),
      PaginatedFormStructureTheme.summaryAside => _summaryAside(
        theme,
        width,
        boundedHeight,
      ),
      PaginatedFormStructureTheme.stepperHeader => _stepperHeader(
        theme,
        boundedHeight,
      ),
      PaginatedFormStructureTheme.modalFrame => _modalFrame(
        theme,
        boundedHeight,
      ),
      PaginatedFormStructureTheme.inverseBands => _inverseBands(
        theme,
        boundedHeight,
      ),
    };
  }

  Component _cardShell(TuiThemeData theme, bool boundedHeight) {
    return Padding(
      padding: const EdgeInsets.all(1),
      child: Container(
        decoration: BoxDecoration(
          color: theme.surface,
          border: BoxBorder.all(
            color: theme.outline,
            style: BoxBorderStyle.rounded,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 1),
            _header(theme),
            const SizedBox(height: 1),
            _bodyArea(boundedHeight),
            Divider(color: theme.outlineVariant),
            _actionsRow(MainAxisAlignment.end),
            const SizedBox(height: 1),
          ],
        ),
      ),
    );
  }

  Component _minimal(TuiThemeData theme, bool boundedHeight) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 1),
          _header(theme),
          Divider(color: theme.outline),
          _bodyArea(boundedHeight),
          Divider(color: theme.outline),
          if (component.layout.actionAlignment case final alignment?)
            _actionsRow(alignment, surface: FormActionSurface.canvas)
          else
            Row(
              children: [
                _backAction(surface: FormActionSurface.canvas),
                const Spacer(),
                _primaryAction(surface: FormActionSurface.canvas),
              ],
            ),
        ],
      ),
    );
  }

  Component _summaryAside(
    TuiThemeData theme,
    double width,
    bool boundedHeight,
  ) {
    final body = _summaryBody(theme, width, boundedHeight);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, top: 1, bottom: 1),
          child: _header(theme),
        ),
        if (boundedHeight) Expanded(child: body) else body,
        Divider(color: theme.outlineVariant),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: _actionsRow(
            MainAxisAlignment.end,
            surface: FormActionSurface.canvas,
          ),
        ),
      ],
    );
  }

  Component _summaryBody(TuiThemeData theme, double width, bool boundedHeight) {
    final asideWidth = width < 64 ? 18.0 : 24.0;
    return Row(
      crossAxisAlignment: boundedHeight
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.start,
      children: [
        Expanded(flex: 7, child: _pagesContent(boundedHeight)),
        const SizedBox(width: 1),
        SizedBox(
          width: asideWidth,
          child: Container(
            decoration: BoxDecoration(
              color: theme.surface,
              border: BoxBorder.all(
                color: theme.outlineVariant,
                style: BoxBorderStyle.rounded,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 1),
                Text(
                  'PROGRESS',
                  style: TextStyle(
                    color: theme.secondary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(_progressText, style: TextStyle(color: theme.secondary)),
                const SizedBox(height: 1),
                for (var i = 0; i < _names.length; i++)
                  _summaryStep(theme, i, _names[i]),
                const SizedBox(height: 1),
              ],
            ),
          ),
        ),
        const SizedBox(width: 1),
      ],
    );
  }

  Component _stepperHeader(TuiThemeData theme, bool boundedHeight) {
    return Column(
      children: [
        const SizedBox(height: 1),
        Row(
          children: [
            const Spacer(),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < _names.length; i++) ...[
                  _stepperNode(theme, i, _names[i]),
                  if (i < _names.length - 1)
                    Text(' ─ ', style: TextStyle(color: theme.outline)),
                ],
              ],
            ),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: const [FormHelpHint(), SizedBox(width: 2)],
              ),
            ),
          ],
        ),
        const SizedBox(height: 1),
        Divider(color: theme.outline),
        _bodyArea(boundedHeight),
        Container(
          width: double.infinity,
          color: theme.surface,
          padding: const EdgeInsets.symmetric(horizontal: 1),
          child: component.layout.actionAlignment == null
              ? Row(
                  children: [
                    _backAction(),
                    Expanded(
                      child: Text(
                        _progressText,
                        style: TextStyle(color: theme.secondary),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                      ),
                    ),
                    _primaryAction(),
                  ],
                )
              : _alignedActionsWithProgress(
                  component.layout.actionAlignment!,
                  Text(
                    _progressText,
                    style: TextStyle(color: theme.secondary),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                  ),
                ),
        ),
      ],
    );
  }

  Component _modalFrame(TuiThemeData theme, bool boundedHeight) {
    return Padding(
      padding: const EdgeInsets.all(1),
      child: Container(
        decoration: BoxDecoration(
          color: theme.surface,
          border: BoxBorder.all(
            color: theme.primary,
            style: BoxBorderStyle.double,
          ),
          title: BorderTitle(
            text: ' STEP ${_fieldSetIndex + 1}/${component.fieldSets.length} ',
            alignment: TitleAlignment.center,
            style: TextStyle(color: theme.primary, fontWeight: FontWeight.bold),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 1),
            _header(theme),
            Divider(color: theme.outlineVariant, style: DividerStyle.double),
            _bodyArea(boundedHeight),
            Divider(color: theme.outlineVariant, style: DividerStyle.double),
            _actionsRow(MainAxisAlignment.center),
            const SizedBox(height: 1),
          ],
        ),
      ),
    );
  }

  Component _inverseBands(TuiThemeData theme, bool boundedHeight) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          color: theme.primary,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _pageHeader,
                  style: TextStyle(
                    color: theme.onPrimary,
                    backgroundColor: theme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 1),
              const FormHelpHint(onAccentBand: true),
            ],
          ),
        ),
        _bodyArea(boundedHeight),
        Container(
          width: double.infinity,
          color: theme.surface,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: component.layout.actionAlignment == null
              ? Row(
                  children: [
                    _backAction(),
                    const Spacer(),
                    Text(_progressText, style: TextStyle(color: theme.outline)),
                    const Spacer(),
                    _primaryAction(),
                  ],
                )
              : _alignedActionsWithProgress(
                  component.layout.actionAlignment!,
                  Text(
                    _progressText,
                    style: TextStyle(color: theme.outline),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                  ),
                ),
        ),
      ],
    );
  }

  Component _bodyArea(
    bool boundedHeight, {
    EdgeInsets padding = EdgeInsets.zero,
  }) {
    final content = _pagesContent(boundedHeight, padding: padding);
    if (!boundedHeight) {
      return content;
    }
    return Expanded(child: content);
  }

  /// Field set bodies use the same bounded-column contract as
  /// [SingleForm]: no internal scrolling, so flex children such as
  /// [Spacer] or [Expanded] lay out exactly as they would in a single
  /// form, and oversized content is the host layout's responsibility.
  Component _pagesContent(
    bool boundedHeight, {
    EdgeInsets padding = EdgeInsets.zero,
  }) {
    return Padding(padding: padding, child: _pagesColumn(boundedHeight));
  }

  Component _pagesColumn(bool boundedHeight) {
    final fieldSets = component.fieldSets;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < fieldSets.length; i++)
          _fieldSet(i, fieldSets[i], boundedHeight: boundedHeight),
      ],
    );
  }

  /// Wraps a field set body so the active set receives the body's bounded
  /// height while inactive sets stay mounted at zero size.
  ///
  /// The wrapper types never change between active and inactive states:
  /// [Flexible] and [SizedBox] update their arguments in place, so field
  /// state survives field set changes. Only the flex factor and
  /// [SizedBox] dimensions vary — a zero flex factor makes the inactive
  /// set a non-flex child that sizes to its zero [SizedBox].
  ///
  /// A set's ambient theme override wraps only its own body; inactive
  /// sets are zero-sized and invisible either way.
  Component _fieldSet(
    int index,
    FieldSet fieldSet, {
    required bool boundedHeight,
  }) {
    final active = index == _fieldSetIndex;
    Component body = FormBodyLayout(
      layout: fieldSet.layout ?? component.layout,
      children: fieldSet.children,
    );
    final setTheme = fieldSet.theme;
    if (setTheme != null) {
      body = TuiTheme(data: setTheme, child: body);
    }
    return Flexible(
      flex: boundedHeight && active ? 1 : 0,
      fit: FlexFit.tight,
      child: SizedBox(
        width: active ? null : 0,
        height: active ? null : 0,
        child: ClipRect(
          child: FieldSetScope(index: index, child: body),
        ),
      ),
    );
  }

  Component _header(TuiThemeData theme) {
    return Row(
      children: [
        Expanded(
          child: Text(
            _pageHeader,
            style: TextStyle(
              color: theme.secondary,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 1),
        const FormHelpHint(),
      ],
    );
  }

  Component _summaryStep(TuiThemeData theme, int index, String name) {
    final active = index == _fieldSetIndex;
    final complete = index < _fieldSetIndex;
    final marker = active
        ? '●'
        : complete
        ? '✓'
        : '○';
    return Text(
      '$marker $name',
      style: TextStyle(
        color: active
            ? theme.primary
            : complete
            ? theme.success
            : theme.outline,
        fontWeight: active ? FontWeight.bold : FontWeight.normal,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Component _stepperNode(TuiThemeData theme, int index, String name) {
    final active = index == _fieldSetIndex;
    final complete = index < _fieldSetIndex;
    final color = active
        ? theme.primary
        : complete
        ? theme.success
        : theme.outline;
    return Container(
      decoration: BoxDecoration(
        color: active ? theme.primary : theme.surface,
        border: BoxBorder.all(color: color, style: BoxBorderStyle.rounded),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Text(
        '${index + 1} $name',
        style: TextStyle(
          color: active ? theme.onPrimary : color,
          backgroundColor: active ? theme.primary : null,
          fontWeight: active ? FontWeight.bold : FontWeight.normal,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  /// Keeps structural progress metadata in the action region while an
  /// explicit layout alignment positions the actions independently.
  Component _alignedActionsWithProgress(
    MainAxisAlignment alignment,
    Component progress,
  ) {
    return SizedBox(
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(child: Center(child: progress)),
          Row(
            mainAxisAlignment: alignment,
            children: [
              _backAction(),
              SizedBox(width: _isFirstPage ? 0 : 1),
              _primaryAction(),
            ],
          ),
        ],
      ),
    );
  }

  Component _actionsRow(
    MainAxisAlignment alignment, {
    FormActionSurface surface = FormActionSurface.surface,
  }) {
    return Row(
      mainAxisAlignment: component.layout.actionAlignment ?? alignment,
      children: [
        _backAction(surface: surface),
        SizedBox(width: _isFirstPage ? 0 : 1),
        _primaryAction(surface: surface),
      ],
    );
  }

  Component _backAction({
    FormActionSurface surface = FormActionSurface.surface,
  }) {
    return SizedBox(
      width: _isFirstPage ? 0 : null,
      height: _isFirstPage ? 0 : null,
      child: ClipRect(
        child: FormAction(
          label: component.backLabel,
          surface: surface,
          focusableWhen: () => !_isFirstPage,
          onActivated: () {
            if (!_isFirstPage) {
              _goToPage(_fieldSetIndex - 1);
            }
          },
        ),
      ),
    );
  }

  Component _primaryAction({
    FormActionSurface surface = FormActionSurface.surface,
  }) {
    if (_isLastPage) {
      if (_activeSet.ownsSubmitAction) {
        return const SizedBox.shrink();
      }
      return FormAction(
        label: _activeSet.submitLabel ?? component.submitLabel,
        primary: true,
        surface: surface,
        onActivated: _submit,
      );
    }
    return FormAction(
      label: component.nextLabel,
      primary: true,
      surface: surface,
      onActivated: () => _goToPage(_fieldSetIndex + 1),
    );
  }
}
