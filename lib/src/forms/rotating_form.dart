import 'package:nocterm/nocterm.dart';

import '../core/form_action.dart';
import '../core/form_controller.dart';
import '../core/form_interaction.dart';
import '../core/form_help_hint.dart';
import '../core/form_layout.dart';
import '../core/form_field.dart';
import '../core/form_scope.dart';

/// The horizontal extent of a [RotatingForm] within the available width.
typedef RotatingFormWidth = FormWidth;

/// The fixed arrangement of a [RotatingForm]'s name selector, rotation
/// actions, and active body.
///
/// A structural theme selects arrangement only; it carries no color palette
/// or color-theme selection. Colors come from the ambient [TuiThemeData].
enum RotatingFormStructureTheme {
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
/// Entries are fixed after mount. [name] identifies the form in the
/// selector strip, in [RotatingFormSubmission.formName], and in
/// [RotatingFormChange.activeName]. [children] is the form body: field
/// components must be direct children, and at least one direct
/// [StatefulFormField] is required. Non-field presentation components may
/// be direct children as well.
///
/// [theme], [submitLabel], [structureTheme], and [width] optionally
/// override the rotating-level defaults for this entry only. [theme]
/// wraps just this entry's active body — fields, presentation children,
/// and Submit — while the navigation shell always uses the outer ambient
/// theme.
class RotatingFormEntry {
  const RotatingFormEntry({
    required this.name,
    required this.children,
    this.theme,
    this.submitLabel,
    this.structureTheme,
    this.width,
    this.layout,
  });

  /// The visible, unique name of this form. Names are trimmed before
  /// display and comparison, so surrounding whitespace is ignored.
  final String name;

  /// The form body: field components in display order plus any direct
  /// presentation components. Children lay out exactly like
  /// [SingleForm]'s — a bounded column with no internal scrolling — so
  /// flex children behave the same way and oversized content is the
  /// host layout's responsibility.
  final List<Component> children;

  /// An optional ambient theme applied only to this entry's active body.
  final TuiThemeData? theme;

  /// An optional Submit label overriding the rotating-level default.
  final String? submitLabel;

  /// An optional structural arrangement overriding the rotating default.
  final RotatingFormStructureTheme? structureTheme;

  /// An optional horizontal extent overriding the rotating default.
  final RotatingFormWidth? width;

  /// Optional body and Submit layout overriding the rotating-level layout
  /// for this entry.
  final FormLayout? layout;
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

/// A form switcher that presents multiple independent, named single-form
/// bodies, exactly one of which is active at a time.
///
/// Switching is destructive: the outgoing form is unmounted, its field
/// state is discarded, and returning to that form later recreates its
/// initial values. A rotating form is not a wizard — names identify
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
///   entries: const [
///     RotatingFormEntry(
///       name: 'Signup',
///       children: [TextInput(label: 'email')],
///     ),
///     RotatingFormEntry(
///       name: 'Profile',
///       children: [TextInput(label: 'display name')],
///     ),
///   ],
/// );
/// ```
///
/// ### Per-entry overrides (`theme`, `submitLabel`, `structureTheme`,
/// ### `width`)
///
/// Each entry may override the rotating-level defaults. Switching forms
/// can then rearrange and resize the whole navigation shell, not merely
/// replace the body:
///
/// ```dart
/// RotatingForm(
///   structureTheme: RotatingFormStructureTheme.minimal,
///   width: RotatingFormWidth.wide,
///   onSubmit: (submission) {},
///   entries: const [
///     RotatingFormEntry(
///       name: 'Signup',
///       children: [TextInput(label: 'email')],
///     ),
///     RotatingFormEntry(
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
/// live snapshot; because inactive forms are unmounted,
/// `FormController.snapshot()` contains only the currently mounted active
/// form's fields. [onFormChanged] is notification-only and fires after an
/// actual committed transition — never for the initial form.
class RotatingForm extends StatefulComponent {
  const RotatingForm({
    super.key,
    required this.entries,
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
  });

  /// The fixed sequence of named forms in selector order. Entries are
  /// compared by configuration after mount; rebuild with equal entry
  /// configuration (for example `const` entries) is safe, while changed
  /// names, overrides, or children throw.
  final List<RotatingFormEntry> entries;

  /// Called with a [RotatingFormSubmission] when Submit is activated in
  /// the active form.
  final void Function(RotatingFormSubmission submission) onSubmit;

  /// The default visible label of the submit action.
  final String submitLabel;

  /// An externally owned controller. When omitted the form creates and
  /// owns one. Because inactive forms are unmounted, the controller only
  /// ever coordinates the currently mounted active form.
  final FormController? controller;

  /// The zero-based index of the initially mounted entry. Rotation after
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
  /// a switch to another entry.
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

  RotatingFormEntry get _activeEntry => component.entries[_activeIndex];

  @override
  void initState() {
    super.initState();
    _validateEntries();
    for (final entry in component.entries) {
      validateUniqueFormFieldLabels(entry.children);
    }
    _names = [for (final entry in component.entries) entry.name.trim()];
    _activeIndex = component.initialIndex;
    _controller.setActiveEntry(_activeIndex, _names[_activeIndex]);
    _lastRegistrationVersion = _controller.registrationVersion;
    _controller.addListener(_handleControllerChange);
  }

  @override
  void didUpdateComponent(covariant RotatingForm oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (!_sameEntries(oldComponent.entries, component.entries)) {
      throw StateError('RotatingForm entries are fixed after mount');
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_handleControllerChange);
    super.dispose();
  }

  static bool _sameEntries(
    List<RotatingFormEntry> a,
    List<RotatingFormEntry> b,
  ) {
    if (identical(a, b)) {
      return true;
    }
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (!_sameEntry(a[i], b[i])) {
        return false;
      }
    }
    return true;
  }

  /// Entries compare by configuration: equal-but-rebuilt instances are
  /// accepted, while any changed name, override, or child component is
  /// rejected. Children compare by identity because components carry no
  /// value equality.
  static bool _sameEntry(RotatingFormEntry a, RotatingFormEntry b) {
    if (identical(a, b)) {
      return true;
    }
    return a.name.trim() == b.name.trim() &&
        identical(a.theme, b.theme) &&
        a.submitLabel == b.submitLabel &&
        a.structureTheme == b.structureTheme &&
        a.width == b.width &&
        a.layout == b.layout &&
        _sameChildren(a.children, b.children);
  }

  static bool _sameChildren(List<Component> a, List<Component> b) {
    if (identical(a, b)) {
      return true;
    }
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (!identical(a[i], b[i])) {
        return false;
      }
    }
    return true;
  }

  void _validateEntries() {
    final entries = component.entries;
    if (entries.isEmpty) {
      throw ArgumentError.value(
        entries,
        'entries',
        'RotatingForm requires at least one entry',
      );
    }
    final names = <String>{};
    for (final entry in entries) {
      if (entry.name.trim().isEmpty) {
        throw ArgumentError.value(
          entry.name,
          'name',
          'RotatingForm entry names must be nonblank',
        );
      }
      if (!names.add(entry.name.trim())) {
        throw ArgumentError.value(
          entry.name,
          'name',
          'Duplicate RotatingForm entry name: "${entry.name.trim()}"',
        );
      }
      final fields = entry.children.whereType<StatefulFormField>();
      if (fields.isEmpty) {
        throw ArgumentError.value(
          entry.name,
          'children',
          'RotatingForm entry "${entry.name}" must contain at least one '
              'direct StatefulFormField',
        );
      }
      final labels = <String>{};
      for (final field in fields) {
        if (!labels.add(field.label)) {
          throw ArgumentError.value(
            field.label,
            'label',
            'Duplicate field label "${field.label}" in RotatingForm entry '
                '"${entry.name}"',
          );
        }
      }
    }
    if (component.initialIndex < 0 ||
        component.initialIndex >= entries.length) {
      throw ArgumentError.value(
        component.initialIndex,
        'initialIndex',
        'RotatingForm initialIndex must be in range '
            '0..${entries.length - 1}',
      );
    }
  }

  void _commitSwitch(int target) {
    if (!component.rotationEnabled) {
      return;
    }
    if (target == _activeIndex ||
        target < 0 ||
        target >= component.entries.length) {
      return;
    }
    final change = RotatingFormChange(
      previousIndex: _activeIndex,
      activeIndex: target,
      activeName: _names[target],
    );
    _controller.setActiveEntry(target, _names[target]);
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
    final count = component.entries.length;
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
    return FormScope(
      controller: _controller,
      child: FormStructureScope(
        describe: () => FormStructureDescription(
          kind: FormStructureKind.rotating,
          entryNames: List.unmodifiable(_names),
          activeEntryIndex: _activeIndex,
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
                final entry = _activeEntry;
                final width = entry.width ?? component.width;
                final boundedHeight = constraints.maxHeight.isFinite;
                final formWidth = width.resolve(constraints.maxWidth);
                return Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: formWidth,
                    height: boundedHeight ? constraints.maxHeight : null,
                    child: _buildStructure(
                      theme,
                      entry,
                      boundedHeight: boundedHeight,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Component _buildStructure(
    TuiThemeData theme,
    RotatingFormEntry entry, {
    required bool boundedHeight,
  }) {
    return switch (entry.structureTheme ?? component.structureTheme) {
      RotatingFormStructureTheme.minimal => _minimal(
        theme,
        entry,
        boundedHeight,
      ),
      RotatingFormStructureTheme.cardShell => _cardShell(
        theme,
        entry,
        boundedHeight,
      ),
      RotatingFormStructureTheme.modalFrame => _modalFrame(
        theme,
        entry,
        boundedHeight,
      ),
      RotatingFormStructureTheme.inverseBands => _inverseBands(
        theme,
        entry,
        boundedHeight,
      ),
    };
  }

  /// The horizontal name selector: a clickable strip for multiple entries,
  /// or a noninteractive label for a single entry.
  Component _selector(
    TuiThemeData theme, {
    required FormActionSurface surface,
    bool onAccentBand = false,
  }) {
    final entries = component.entries;
    if (entries.length == 1) {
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

  Component _submitAction(RotatingFormEntry entry, FormLayout layout) {
    final action = GestureDetector(
      onTap: _submit,
      child: FormAction(
        label: entry.submitLabel ?? component.submitLabel,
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

  /// The active body: the entry's children plus its Submit action,
  /// optionally wrapped in the entry's own ambient theme.
  Component _body(RotatingFormEntry entry) {
    final layout = entry.layout ?? component.layout;
    Component body = FormBodyLayout(
      layout: layout,
      children: entry.children,
      trailing: _submitAction(entry, layout),
    );
    final entryTheme = entry.theme;
    if (entryTheme != null) {
      body = TuiTheme(data: entryTheme, child: body);
    }
    return body;
  }

  /// The body area matches [SingleForm]'s layout contract: children sit in
  /// a bounded [Column] with no internal scrolling, so flex children such
  /// as [Spacer] or [Expanded] behave exactly as they do in a single form.
  /// Content taller than the shell is the host layout's responsibility to
  /// scroll or clip.
  Component _bodyArea(
    RotatingFormEntry entry,
    bool boundedHeight, {
    EdgeInsets padding = EdgeInsets.zero,
  }) {
    final content = Padding(padding: padding, child: _body(entry));
    if (!boundedHeight) {
      return content;
    }
    return Expanded(child: content);
  }

  Component _minimal(
    TuiThemeData theme,
    RotatingFormEntry entry,
    bool boundedHeight,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 1),
          _controlsRow(theme, surface: FormActionSurface.canvas),
          Divider(color: theme.outline),
          _bodyArea(entry, boundedHeight),
          Divider(color: theme.outline),
        ],
      ),
    );
  }

  Component _cardShell(
    TuiThemeData theme,
    RotatingFormEntry entry,
    bool boundedHeight,
  ) {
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
            _controlsRow(theme, surface: FormActionSurface.surface),
            const SizedBox(height: 1),
            Divider(color: theme.outlineVariant),
            _bodyArea(entry, boundedHeight),
            const SizedBox(height: 1),
          ],
        ),
      ),
    );
  }

  Component _modalFrame(
    TuiThemeData theme,
    RotatingFormEntry entry,
    bool boundedHeight,
  ) {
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
            text: ' ${_names[_activeIndex]} ',
            alignment: TitleAlignment.center,
            style: TextStyle(color: theme.primary, fontWeight: FontWeight.bold),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 1),
            _modalControls(theme),
            Divider(color: theme.outlineVariant, style: DividerStyle.double),
            _bodyArea(entry, boundedHeight),
            Divider(color: theme.outlineVariant, style: DividerStyle.double),
            const SizedBox(height: 1),
          ],
        ),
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
    if (component.entries.length == 1) {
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
        if (component.entries.length > 1)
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
    RotatingFormEntry entry,
    bool boundedHeight,
  ) {
    final multi = component.entries.length > 1;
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
        _bodyArea(entry, boundedHeight),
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

  /// Scrolls the strip just enough to keep the highlighted name visible.
  /// Item offsets are computed from the deterministic strip layout: each
  /// name renders as `' name '` plus a one-cell separator.
  void _ensureHighlightVisible() {
    var offset = 0.0;
    for (var i = 0; i < _highlight; i++) {
      offset += component.names[i].length + 3;
    }
    _scrollController.ensureVisible(
      itemOffset: offset,
      itemExtent: component.names[_highlight].length + 2,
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
    return GestureDetector(
      onTap: component.enabled ? () => component.onCommit(index) : null,
      child: Text(
        ' ${component.names[index]} ',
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
              _nameItem(theme, i, highlight, focused),
              const SizedBox(width: 1),
            ],
          ],
        ),
      ),
    );
  }
}
