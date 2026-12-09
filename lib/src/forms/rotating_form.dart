import 'package:nocterm/nocterm.dart';

import '../ascii/ascii_chrome.dart';
import '../ascii/ascii_skin.dart';
import '../ascii/ascii_theme_profile.dart';
import '../ascii/ascii_treatments.dart';
import '../core/form_action.dart';
import '../core/form_controller.dart';
import '../core/form_interaction.dart';
import '../core/form_help_hint.dart';
import '../core/form_layout.dart';
import '../core/form_field.dart';
import '../core/form_scope.dart';
import 'field_set.dart';

/// The horizontal extent of a [RotatingForm] within the available width.
typedef RotatingFormWidth = FormWidth;

/// The fixed arrangement of a [RotatingForm]'s name selector, rotation
/// actions, and active body.
///
/// A structural theme selects arrangement only; it carries no color palette
/// or color-theme selection. Colors come from the ambient [TuiThemeData].
enum RotatingFormStructureTheme implements FormStructureTheme {
  /// A top control row with the active body below.
  minimal,

  /// A contained/bordered card treatment with top controls.
  cardShell,

  /// A dialog-like frame with centered top controls.
  modalFrame,

  /// Clickable names in a top accent band; rotation actions in a bottom
  /// band.
  inverseBands,
}

/// One named, independent form body inside a [RotatingForm].
///
/// Retained for source compatibility; use [FieldSet] directly. Rotating
/// forms additionally require at least one direct [StatefulFormField]
/// per set.
@Deprecated('Use FieldSet instead')
class RotatingFormEntry extends FieldSet {
  const RotatingFormEntry({
    required super.name,
    required super.children,
    super.theme,
    super.submitLabel,
    RotatingFormStructureTheme? structureTheme,
    super.width,
    super.layout,
  }) : super(structureTheme: structureTheme);
}

/// The fixed result emitted when Submit is activated inside a
/// [RotatingForm].
///
/// [values] is the label-keyed submission map of the active form only,
/// materialized at activation; later edits cannot mutate it.
class RotatingFormSubmission {
  const RotatingFormSubmission({
    required this.formName,
    required this.formIndex,
    required this.values,
  });

  /// The name of the form that produced this submission.
  final String formName;

  /// The zero-based index of the form that produced this submission.
  final int formIndex;

  /// The active form's label-keyed values, fixed at activation.
  final Map<String, Object?> values;
}

/// Notification that a [RotatingForm] committed a switch to a different
/// form.
class RotatingFormChange {
  const RotatingFormChange({
    required this.previousIndex,
    required this.activeIndex,
    required this.activeName,
  });

  /// The zero-based index of the form that was active before the switch.
  final int previousIndex;

  /// The zero-based index of the now-active form.
  final int activeIndex;

  /// The name of the now-active form.
  final String activeName;
}

/// A form switcher that presents multiple independent, named field sets,
/// exactly one of which is active at a time.
///
/// Switching is destructive: the outgoing field set is unmounted, its
/// field state is discarded, and returning to that set later recreates
/// its initial values. A rotating form is not a wizard — names identify
/// independent workflows, not steps, and no positional metadata such as
/// `2/5` is displayed.
///
/// Rotation is internally owned: terminal users move through a clickable
/// name strip, Previous/Next actions, or Tab traversal. There is no
/// imperative rotation API; consuming applications may choose only
/// [initialIndex].
///
/// ### Basic usage
///
/// ```dart
/// RotatingForm(
///   onSubmit: (submission) => print(submission.values),
///   fieldSets: const [
///     FieldSet(
///       name: 'Signup',
///       children: [TextInput(label: 'email')],
///     ),
///     FieldSet(
///       name: 'Profile',
///       children: [TextInput(label: 'display name')],
///     ),
///   ],
/// );
/// ```
///
/// ### Per-set overrides (`theme`, `submitLabel`, `structureTheme`,
/// ### `width`)
///
/// Each field set may override the rotating-level defaults. Switching
/// field sets can then rearrange and resize the whole navigation shell,
/// not merely replace the body:
///
/// ```dart
/// RotatingForm(
///   structureTheme: RotatingFormStructureTheme.minimal,
///   width: RotatingFormWidth.wide,
///   onSubmit: (submission) {},
///   fieldSets: const [
///     FieldSet(
///       name: 'Signup',
///       children: [TextInput(label: 'email')],
///     ),
///     FieldSet(
///       name: 'Review',
///       structureTheme: RotatingFormStructureTheme.inverseBands,
///       submitLabel: 'Finish',
///       children: [FormNote('Ready to submit.')],
///     ),
///   ],
/// );
/// ```
///
/// ### External coordination (`controller`, `onFormChanged`)
///
/// Supply a [FormController] via [controller] to inspect focus or read a
/// live snapshot; because inactive field sets are unmounted,
/// `FormController.snapshot()` contains only the currently mounted active
/// set's fields. [onFormChanged] is notification-only and fires after an
/// actual committed transition — never for the initial field set.
class RotatingForm extends StatefulComponent {
  const RotatingForm({
    super.key,
    List<FieldSet>? fieldSets,
    @Deprecated('Use fieldSets')
    // ignore: deprecated_member_use
    List<RotatingFormEntry>? entries,
    required this.onSubmit,
    this.submitLabel = 'Submit',
    this.controller,
    this.initialIndex = 0,
    this.onFormChanged,
    this.structureTheme = RotatingFormStructureTheme.minimal,
    this.width = RotatingFormWidth.full,
    this.rotationEnabled = true,
    this.layout = const FormLayout(),
    this.navigationChord = const FormKeyChord.ctrl(LogicalKey.keyX),
    this.vimNavigation = false,
    this.leadingHelpSections = const [],
    this.trailingHelpSections = const [],
    this.fieldHelpHints = const {},
  }) : fieldSets = fieldSets ?? entries ?? const [],
       assert(
         fieldSets == null || entries == null,
         'Provide either fieldSets or entries, not both',
       );

  /// The fixed sequence of named field sets in selector order. Field
  /// sets are compared by configuration after mount; rebuild with equal
  /// set configuration (for example `const` sets) is safe, while changed
  /// names, overrides, or children throw.
  final List<FieldSet> fieldSets;

  /// The fixed field set sequence; retained for source compatibility.
  @Deprecated('Use fieldSets instead')
  List<FieldSet> get entries => fieldSets;

  /// Called with a [RotatingFormSubmission] when Submit is activated in
  /// the active form.
  final void Function(RotatingFormSubmission submission) onSubmit;

  /// The default visible label of the submit action.
  final String submitLabel;

  /// An externally owned controller. When omitted the form creates and
  /// owns one. Because inactive forms are unmounted, the controller only
  /// ever coordinates the currently mounted active form.
  final FormController? controller;

  /// The zero-based index of the initially mounted field set. Rotation after
  /// mount is user-controlled; later changes to this value are ignored.
  final int initialIndex;

  /// Notification-only callback fired after an actual committed
  /// transition to a different form. Never fires for the initial form.
  final void Function(RotatingFormChange change)? onFormChanged;

  /// The default structural arrangement of the navigation shell.
  final RotatingFormStructureTheme structureTheme;

  /// The default horizontal extent of the form within the available
  /// width.
  final RotatingFormWidth width;

  /// Whether rotation controls (name strip, Previous, and Next) can commit
  /// a switch to another field set.
  ///
  /// When `false`, rotation controls remain visible but cannot commit a
  /// switch via keyboard, mouse, or traversal activation.
  final bool rotationEnabled;

  /// Rotating-level body layout default and Submit alignment.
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
  State<RotatingForm> createState() => _RotatingFormState();
}

class _RotatingFormState extends State<RotatingForm> {
  late final FormController _controller =
      component.controller ?? FormController();

  late int _activeIndex;
  late final List<String> _names;
  var _focusFirstFieldPending = true;
  late int _lastRegistrationVersion;

  FieldSet get _activeSet => component.fieldSets[_activeIndex];

  @override
  void initState() {
    super.initState();
    _validateFieldSets();
    for (final fieldSet in component.fieldSets) {
      validateUniqueFormFieldLabels(fieldSet.children);
    }
    _names = validateFieldSetNames(component.fieldSets, 'RotatingForm');
    _activeIndex = component.initialIndex;
    _controller.setActiveFieldSet(_activeIndex, _names[_activeIndex]);
    _lastRegistrationVersion = _controller.registrationVersion;
    _controller.addListener(_handleControllerChange);
  }

  @override
  void didUpdateComponent(covariant RotatingForm oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (!_sameFieldSets(oldComponent.fieldSets, component.fieldSets)) {
      throw StateError('RotatingForm field sets are fixed after mount');
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_handleControllerChange);
    super.dispose();
  }

  static bool _sameFieldSets(List<FieldSet> a, List<FieldSet> b) {
    if (identical(a, b)) {
      return true;
    }
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (!a[i].configurationEquals(b[i])) {
        return false;
      }
    }
    return true;
  }

  void _validateFieldSets() {
    final fieldSets = component.fieldSets;
    if (fieldSets.isEmpty) {
      throw ArgumentError.value(
        fieldSets,
        'fieldSets',
        'RotatingForm requires at least one field set',
      );
    }
    validateFieldSetNames(fieldSets, 'RotatingForm');
    for (final fieldSet in fieldSets) {
      if (fieldSet.structureTheme is! RotatingFormStructureTheme?) {
        throw ArgumentError.value(
          fieldSet.structureTheme,
          'structureTheme',
          'RotatingForm field set "${fieldSet.name}" uses a structure '
              'theme outside the RotatingFormStructureTheme family',
        );
      }
      final fields = fieldSet.children.whereType<StatefulFormField>();
      if (fields.isEmpty) {
        throw ArgumentError.value(
          fieldSet.name,
          'children',
          'RotatingForm field set "${fieldSet.name}" must contain at '
              'least one direct StatefulFormField',
        );
      }
      final labels = <String>{};
      for (final field in fields) {
        if (!labels.add(field.label)) {
          throw ArgumentError.value(
            field.label,
            'label',
            'Duplicate field label "${field.label}" in RotatingForm field '
                'set "${fieldSet.name}"',
          );
        }
      }
    }
    if (component.initialIndex < 0 ||
        component.initialIndex >= fieldSets.length) {
      throw ArgumentError.value(
        component.initialIndex,
        'initialIndex',
        'RotatingForm initialIndex must be in range '
            '0..${fieldSets.length - 1}',
      );
    }
  }

  void _commitSwitch(int target) {
    if (!component.rotationEnabled) {
      return;
    }
    if (target == _activeIndex ||
        target < 0 ||
        target >= component.fieldSets.length) {
      return;
    }
    final change = RotatingFormChange(
      previousIndex: _activeIndex,
      activeIndex: target,
      activeName: _names[target],
    );
    _controller.setActiveFieldSet(target, _names[target]);
    setState(() {
      _activeIndex = target;
      _focusFirstFieldPending = true;
    });
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      component.onFormChanged?.call(change);
    });
  }

  void _rotate(int delta) {
    final count = component.fieldSets.length;
    _commitSwitch((_activeIndex + delta + count) % count);
  }

  bool _navigateStructural(int delta) {
    if (component.rotationEnabled) {
      _rotate(delta);
    }
    return true;
  }

  void _submit() {
    component.onSubmit(
      RotatingFormSubmission(
        formName: _names[_activeIndex],
        formIndex: _activeIndex,
        values: _controller.snapshot(),
      ),
    );
  }

  /// Moves focus to the first field of the mounted form during the
  /// registration cascade, before the fields' first build, so the focus
  /// indicator renders in the same frame.
  ///
  /// Only participant registrations advance [FormController
  /// .registrationVersion]; teardown unregistrations and traversal focus
  /// moves leave it unchanged, so a pending request survives the outgoing
  /// form's disposal and resolves on the incoming form's first field.
  void _handleControllerChange() {
    final version = _controller.registrationVersion;
    if (version == _lastRegistrationVersion) {
      return;
    }
    _lastRegistrationVersion = version;
    if (_focusFirstFieldPending && _controller.focusFirstField()) {
      _focusFirstFieldPending = false;
    }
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
            kind: FormStructureKind.rotating,
            fieldSetNames: List.unmodifiable(_names),
            activeFieldSetIndex: _activeIndex,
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
                // The key forces a full remount of the shell and body on every
                // committed switch, so outgoing field state is destroyed and all
                // participants re-register in visual order.
                key: ValueKey(_activeIndex),
                builder: (context, constraints) {
                  final theme = TuiTheme.of(context);
                  final fieldSet = _activeSet;
                  final width = fieldSet.width ?? component.width;
                  final boundedHeight = constraints.maxHeight.isFinite;
                  final formWidth = width.resolve(constraints.maxWidth);
                  return Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      width: formWidth,
                      height: boundedHeight ? constraints.maxHeight : null,
                      child: _buildStructure(
                        theme,
                        fieldSet,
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
    TuiThemeData theme,
    FieldSet fieldSet, {
    required bool boundedHeight,
  }) {
    return switch (fieldSet.structureTheme as RotatingFormStructureTheme? ??
        component.structureTheme) {
      RotatingFormStructureTheme.minimal => _minimal(
        theme,
        fieldSet,
        boundedHeight,
      ),
      RotatingFormStructureTheme.cardShell => _cardShell(
        theme,
        fieldSet,
        boundedHeight,
      ),
      RotatingFormStructureTheme.modalFrame => _modalFrame(
        theme,
        fieldSet,
        boundedHeight,
      ),
      RotatingFormStructureTheme.inverseBands => _inverseBands(
        theme,
        fieldSet,
        boundedHeight,
      ),
    };
  }

  /// The horizontal name selector: a clickable strip for multiple field
  /// sets, or a noninteractive label for a single field set.
  Component _selector(
    TuiThemeData theme, {
    required FormActionSurface surface,
    bool onAccentBand = false,
  }) {
    final fieldSets = component.fieldSets;
    if (fieldSets.length == 1) {
      return _nameLabel(theme, surface, onAccentBand);
    }
    return _NameStrip(
      names: _names,
      activeIndex: _activeIndex,
      surface: surface,
      onAccentBand: onAccentBand,
      enabled: component.rotationEnabled,
      onCommit: _commitSwitch,
    );
  }

  Component _nameLabel(
    TuiThemeData theme,
    FormActionSurface surface,
    bool onAccentBand,
  ) {
    final color = onAccentBand
        ? theme.onPrimary
        : _onSurfaceForeground(theme, surface);
    return Text(
      ' ${_names[_activeIndex]} ',
      style: TextStyle(color: color, fontWeight: FontWeight.bold),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Component _previousAction({
    FormActionSurface surface = FormActionSurface.surface,
  }) {
    return _navAction('Previous form', -1, surface: surface);
  }

  Component _nextAction({
    FormActionSurface surface = FormActionSurface.surface,
  }) {
    return _navAction('Next form', 1, surface: surface);
  }

  Component _navAction(
    String label,
    int delta, {
    required FormActionSurface surface,
  }) {
    return GestureDetector(
      onTap: () => _rotate(delta),
      child: FormAction(
        label: label,
        surface: surface,
        focusableWhen: () => component.rotationEnabled,
        onActivated: () => _rotate(delta),
      ),
    );
  }

  Component _submitAction(FieldSet fieldSet, FormLayout layout) {
    final action = GestureDetector(
      onTap: _submit,
      child: FormAction(
        label: fieldSet.submitLabel ?? component.submitLabel,
        primary: true,
        onActivated: _submit,
      ),
    );
    final alignment = layout.actionAlignment;
    if (alignment == null) {
      return Row(children: [action]);
    }
    return Row(mainAxisAlignment: alignment, children: [action]);
  }

  /// The active body: the fieldSet's children plus its Submit action,
  /// optionally wrapped in the fieldSet's own ambient theme.
  Component _body(FieldSet fieldSet) {
    final layout = fieldSet.layout ?? component.layout;
    Component body = FormBodyLayout(
      layout: layout,
      children: fieldSet.children,
      trailing: fieldSet.ownsSubmitAction
          ? null
          : _submitAction(fieldSet, layout),
    );
    final setTheme = fieldSet.theme;
    if (setTheme != null) {
      body = TuiTheme(data: setTheme, child: body);
    }
    return body;
  }

  /// The body area matches [SingleForm]'s layout contract: children sit in
  /// a bounded [Column] with no internal scrolling, so flex children such
  /// as [Spacer] or [Expanded] behave exactly as they do in a single form.
  /// Content taller than the shell is the host layout's responsibility to
  /// scroll or clip.
  Component _bodyArea(
    FieldSet fieldSet,
    bool boundedHeight, {
    EdgeInsets padding = EdgeInsets.zero,
  }) {
    final content = Padding(padding: padding, child: _body(fieldSet));
    if (!boundedHeight) {
      return content;
    }
    return Expanded(child: content);
  }

  Component _minimal(
    TuiThemeData theme,
    FieldSet fieldSet,
    bool boundedHeight,
  ) {
    final chrome = AsciiChrome.maybeOf(context);
    Component outlineRule() {
      if (chrome == null) {
        return Divider(color: theme.outline);
      }
      return chrome.horizontalRule(color: theme.outline);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 1),
          _controlsRow(theme, surface: FormActionSurface.canvas),
          outlineRule(),
          _bodyArea(fieldSet, boundedHeight),
          outlineRule(),
        ],
      ),
    );
  }

  Component _cardShell(
    TuiThemeData theme,
    FieldSet fieldSet,
    bool boundedHeight,
  ) {
    final chrome = AsciiChrome.maybeOf(context);
    final innerRule = chrome == null
        ? Divider(color: theme.outlineVariant)
        : chrome.horizontalRule(color: theme.outlineVariant);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 1),
        _controlsRow(theme, surface: FormActionSurface.surface),
        const SizedBox(height: 1),
        innerRule,
        _bodyArea(fieldSet, boundedHeight),
        const SizedBox(height: 1),
      ],
    );
    const innerPadding = EdgeInsets.symmetric(horizontal: 2);
    return Padding(
      padding: const EdgeInsets.all(1),
      child: chrome == null
          ? Container(
              decoration: BoxDecoration(
                color: theme.surface,
                border: BoxBorder.all(
                  color: theme.outline,
                  style: BoxBorderStyle.rounded,
                ),
              ),
              padding: innerPadding,
              child: content,
            )
          : chrome.shellFrame(
              color: theme.outline,
              backgroundColor: theme.surface,
              padding: innerPadding,
              child: content,
            ),
    );
  }

  /// The modal frame title in ASCII mode. The active field-set name is
  /// user-supplied and never rewritten; selective shell treatments may only
  /// surround it with Noctua-owned chrome on this existing title surface.
  ///
  /// Rotating forms carry no positional or completion metadata, so Mission
  /// Control can brand the module heading but must not add counters, and
  /// treatments without an honest rotating title surface fall back to the
  /// plain name.
  String _asciiModalTitle(AsciiThemeProfile profile) {
    final name = _names[_activeIndex];
    return switch (profile.shellTreatment) {
      AsciiShellTreatment.missionControl => '$name MODULE',
      AsciiShellTreatment.nightOwl => '(o o) $name',
      _ => name,
    };
  }

  Component _modalFrame(
    TuiThemeData theme,
    FieldSet fieldSet,
    bool boundedHeight,
  ) {
    final chrome = AsciiChrome.maybeOf(context);
    final titleStyle = TextStyle(
      color: theme.primary,
      fontWeight: FontWeight.bold,
    );
    Component innerRule() {
      if (chrome == null) {
        return Divider(color: theme.outlineVariant, style: DividerStyle.double);
      }
      return chrome.horizontalRule(color: theme.outlineVariant);
    }

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 1),
        _modalControls(theme),
        innerRule(),
        _bodyArea(fieldSet, boundedHeight),
        innerRule(),
        const SizedBox(height: 1),
      ],
    );
    const innerPadding = EdgeInsets.symmetric(horizontal: 3);
    return Padding(
      padding: const EdgeInsets.all(1),
      child: chrome == null
          ? Container(
              decoration: BoxDecoration(
                color: theme.surface,
                border: BoxBorder.all(
                  color: theme.primary,
                  style: BoxBorderStyle.double,
                ),
                title: BorderTitle(
                  text: ' ${_names[_activeIndex]} ',
                  alignment: TitleAlignment.center,
                  style: titleStyle,
                ),
              ),
              padding: innerPadding,
              child: content,
            )
          : chrome.shellFrame(
              emphasized: true,
              color: theme.primary,
              backgroundColor: theme.surface,
              padding: innerPadding,
              title: _asciiModalTitle(chrome.profile),
              titleAlignment: TitleAlignment.center,
              titleStyle: titleStyle,
              child: content,
            ),
    );
  }

  /// Top control row shared by [minimal] and [cardShell]: selector first,
  /// then Previous and Next, matching the theme's traversal order.
  Component _controlsRow(
    TuiThemeData theme, {
    required FormActionSurface surface,
  }) {
    final selector = Expanded(child: _selector(theme, surface: surface));
    if (component.fieldSets.length == 1) {
      return Row(
        children: [selector, const SizedBox(width: 1), const FormHelpHint()],
      );
    }
    final actions = [
      _previousAction(surface: surface),
      const SizedBox(width: 1),
      _nextAction(surface: surface),
    ];
    final alignment = component.layout.actionAlignment;
    if (alignment != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              selector,
              const SizedBox(width: 1),
              const FormHelpHint(),
            ],
          ),
          Row(mainAxisAlignment: alignment, children: actions),
        ],
      );
    }
    return Row(
      children: [
        selector,
        ...actions,
        const SizedBox(width: 1),
        const FormHelpHint(),
      ],
    );
  }

  /// [modalFrame] controls: the selector on its own row with Previous and
  /// Next centered beneath it.
  Component _modalControls(TuiThemeData theme) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _selector(theme, surface: FormActionSurface.surface),
            ),
            const SizedBox(width: 1),
            const FormHelpHint(),
          ],
        ),
        if (component.fieldSets.length > 1)
          Row(
            mainAxisAlignment:
                component.layout.actionAlignment ?? MainAxisAlignment.center,
            children: [
              _previousAction(surface: FormActionSurface.surface),
              const SizedBox(width: 1),
              _nextAction(surface: FormActionSurface.surface),
            ],
          ),
      ],
    );
  }

  Component _inverseBands(
    TuiThemeData theme,
    FieldSet fieldSet,
    bool boundedHeight,
  ) {
    final multi = component.fieldSets.length > 1;
    return Column(
      children: [
        Container(
          width: double.infinity,
          color: theme.primary,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              Expanded(
                child: _selector(
                  theme,
                  surface: FormActionSurface.surface,
                  onAccentBand: true,
                ),
              ),
              const SizedBox(width: 1),
              const FormHelpHint(onAccentBand: true),
            ],
          ),
        ),
        _bodyArea(fieldSet, boundedHeight),
        if (multi)
          Container(
            width: double.infinity,
            color: theme.surface,
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: component.layout.actionAlignment == null
                ? Row(
                    children: [
                      _previousAction(surface: FormActionSurface.surface),
                      const Spacer(),
                      _nextAction(surface: FormActionSurface.surface),
                    ],
                  )
                : Row(
                    mainAxisAlignment: component.layout.actionAlignment!,
                    children: [
                      _previousAction(surface: FormActionSurface.surface),
                      const SizedBox(width: 1),
                      _nextAction(surface: FormActionSurface.surface),
                    ],
                  ),
          ),
      ],
    );
  }
}

/// The foreground role paired with [surface]: `onSurface` text on a
/// surface fill, `onBackground` text on the bare canvas.
Color _onSurfaceForeground(TuiThemeData theme, FormActionSurface surface) {
  return surface == FormActionSurface.surface
      ? theme.onSurface
      : theme.onBackground;
}

/// The clickable horizontal name selector for a [RotatingForm].
///
/// The strip is a single composite Tab stop: arrow keys move a highlight
/// without committing, Enter or Space commits the highlighted form, and
/// Escape or focus loss reverts the highlight to the active form. Names
/// scroll horizontally when they overflow the available width.
class _NameStrip extends StatefulComponent {
  const _NameStrip({
    required this.names,
    required this.activeIndex,
    required this.onCommit,
    this.surface = FormActionSurface.canvas,
    this.onAccentBand = false,
    this.enabled = true,
  });

  /// The visible names in selector order.
  final List<String> names;

  /// The index of the currently active form.
  final int activeIndex;

  /// Called with the highlighted index when the user commits a selection.
  final void Function(int index) onCommit;

  /// The surface the strip is rendered on, pairing normal name text with
  /// the matching `on*` foreground role.
  final FormActionSurface surface;

  /// Whether the strip sits on a primary-filled accent band.
  final bool onAccentBand;

  /// Whether the strip can receive focus or commit a switch.
  final bool enabled;

  @override
  State<_NameStrip> createState() => _NameStripState();
}

class _NameStripState extends State<_NameStrip> {
  FormController? _controller;
  int? _token;
  final _scrollController = ScrollController();
  late int _highlight = component.activeIndex;

  /// The combined width of the active skin's action delimiters, cached
  /// during build so scroll math outside the build phase stays correct.
  /// Zero in compatibility mode, where names render unbracketed.
  var _activeDelimiterWidth = 0;

  // `mounted` stays true while the element is inactive (deactivated but
  // not yet unmounted); controller notifications can arrive in that
  // window during a form switch, so setState must be gated on the
  // element lifecycle instead.
  var _elementActive = true;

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

  bool get _isFocused {
    final controller = _controller;
    final token = _token;
    if (controller == null || token == null) {
      return false;
    }
    return controller.isFocused(token);
  }

  @override
  void initState() {
    super.initState();
    _highlight = component.activeIndex;
    _scheduleEnsureVisible();
  }

  @override
  void didUpdateComponent(covariant _NameStrip oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (oldComponent.activeIndex != component.activeIndex) {
      _highlight = component.activeIndex;
      _scheduleEnsureVisible();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = FormScope.maybeOf(context);
    if (controller == _controller) {
      return;
    }
    _unregister();
    _controller = controller;
    if (controller != null) {
      _token = controller.registerAction(
        focusableWhen: () => component.enabled,
      );
      controller.addListener(_handleControllerChange);
    }
  }

  @override
  void dispose() {
    _unregister();
    _scrollController.dispose();
    super.dispose();
  }

  void _unregister() {
    final controller = _controller;
    final token = _token;
    if (controller != null && token != null) {
      controller.removeListener(_handleControllerChange);
      controller.unregister(token);
    }
    _controller = null;
    _token = null;
  }

  void _handleControllerChange() {
    if (!mounted || !_elementActive) {
      return;
    }
    if (!_isFocused && _highlight != component.activeIndex) {
      _highlight = component.activeIndex;
    }
    setState(() {});
    _scheduleEnsureVisible();
  }

  bool _handleKey(KeyboardEvent event) {
    if (!component.enabled) {
      return false;
    }
    final key = event.logicalKey;
    if (key == LogicalKey.arrowLeft || key == LogicalKey.arrowRight) {
      final count = component.names.length;
      setState(() {
        _highlight =
            (_highlight + (key == LogicalKey.arrowRight ? 1 : -1) + count) %
            count;
      });
      _ensureHighlightVisible();
      return true;
    }
    if (key == LogicalKey.enter || key == LogicalKey.space) {
      component.onCommit(_highlight);
      return true;
    }
    if (key == LogicalKey.escape) {
      setState(() => _highlight = component.activeIndex);
      _ensureHighlightVisible();
      return true;
    }
    return false;
  }

  /// Scrolls the highlight into view after the current frame, covering
  /// focus gain, Escape/focus-loss reverts, and the initial mount where
  /// the active name may start off-screen.
  void _scheduleEnsureVisible() {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted && _elementActive) {
        _ensureHighlightVisible();
      }
    });
  }

  /// The terminal-cell width of one strip item. In compatibility mode each
  /// name renders as `' name '`; in ASCII mode the active item additionally
  /// carries the skin's action delimiters, so its extent grows by exactly
  /// their combined width.
  double _itemExtent(int index) {
    var extent = component.names[index].length + 2.0;
    if (index == component.activeIndex) {
      extent += _activeDelimiterWidth;
    }
    return extent;
  }

  /// Scrolls the strip just enough to keep the highlighted name visible.
  /// Item offsets are computed from the deterministic strip layout: each
  /// item renders as [_itemExtent] plus a one-cell separator.
  void _ensureHighlightVisible() {
    var offset = 0.0;
    for (var i = 0; i < _highlight; i++) {
      offset += _itemExtent(i) + 1;
    }
    _scrollController.ensureVisible(
      itemOffset: offset,
      itemExtent: _itemExtent(_highlight),
    );
  }

  Color _normalColor(TuiThemeData theme) {
    if (component.onAccentBand) {
      return theme.onPrimary;
    }
    return _onSurfaceForeground(theme, component.surface);
  }

  Component _nameItem(
    TuiThemeData theme,
    int index,
    int highlight,
    bool stripFocused,
    AsciiSkin? skin,
  ) {
    final isActive = index == component.activeIndex;
    final isHighlightTarget = stripFocused && index == highlight;
    final isHighlight = isHighlightTarget && !isActive;
    final Color? foreground;
    final Color? background;
    final FontWeight weight;
    if (isActive) {
      foreground = component.onAccentBand ? theme.primary : theme.onPrimary;
      background = component.onAccentBand ? theme.onPrimary : theme.primary;
      weight = FontWeight.bold;
    } else if (isHighlight) {
      foreground = component.onAccentBand ? theme.onPrimary : theme.secondary;
      background = null;
      weight = FontWeight.bold;
    } else {
      foreground = _normalColor(theme);
      background = null;
      weight = FontWeight.normal;
    }
    // In ASCII mode the active item additionally carries the skin's action
    // delimiters, so the active form remains identifiable without relying
    // on color alone. The user-supplied name itself is never rewritten.
    final name = component.names[index];
    final text = skin != null && isActive
        ? '${skin.actionPrefix} $name ${skin.actionSuffix}'
        : ' $name ';
    return GestureDetector(
      onTap: component.enabled ? () => component.onCommit(index) : null,
      child: Text(
        text,
        style: TextStyle(
          color: foreground,
          backgroundColor: background,
          fontWeight: weight,
          decoration: isHighlightTarget ? TextDecoration.underline : null,
        ),
        maxLines: 1,
      ),
    );
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final skin = AsciiChrome.skinOf(context);
    _activeDelimiterWidth = skin == null
        ? 0
        : skin.actionPrefix.length + skin.actionSuffix.length;
    final focused = _isFocused;
    final highlight = focused ? _highlight : component.activeIndex;
    return Focusable(
      focused: focused,
      onKeyEvent: _handleKey,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        controller: _scrollController,
        child: Row(
          children: [
            for (var i = 0; i < component.names.length; i++) ...[
              _nameItem(theme, i, highlight, focused, skin),
              const SizedBox(width: 1),
            ],
          ],
        ),
      ),
    );
  }
}
