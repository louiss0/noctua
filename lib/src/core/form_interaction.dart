import 'package:nocterm/nocterm.dart';

import '../ascii/ascii_chrome.dart';
import 'form_controller.dart';
import 'form_overflow.dart';

/// A keyboard chord used to activate a form interaction mode.
///
/// ```dart
/// const FormKeyChord(LogicalKey.keyN, ctrl: true)
/// ```
///
/// The named modifier parameters default to false; combine them exactly:
///
/// ```dart
/// const FormKeyChord(
///   LogicalKey.keyP,
///   ctrl: true,
///   shift: true,
/// )
/// ```
///
/// Alt and Meta participate in exact chord matching too:
///
/// ```dart
/// const FormKeyChord(
///   LogicalKey.enter,
///   alt: true,
///   meta: true,
/// )
/// ```
final class FormKeyChord {
  const FormKeyChord(
    this.logicalKey, {
    this.ctrl = false,
    this.shift = false,
    this.alt = false,
    this.meta = false,
  });

  /// Creates a Ctrl+key chord.
  const FormKeyChord.ctrl(this.logicalKey)
    : ctrl = true,
      shift = false,
      alt = false,
      meta = false;

  /// The non-modifier key.
  final LogicalKey logicalKey;
  final bool ctrl;
  final bool shift;
  final bool alt;
  final bool meta;

  /// Whether [event] exactly uses this chord's configured modifier states.
  bool matches(KeyboardEvent event) {
    return event.matches(
      logicalKey,
      ctrl: ctrl,
      shift: shift,
      alt: alt,
      meta: meta,
    );
  }

  /// Human-readable chord text for generated help.
  String get label {
    return [
      if (ctrl) 'Ctrl',
      if (shift) 'Shift',
      if (alt) 'Alt',
      if (meta) 'Meta',
      _keyLabel(logicalKey),
    ].join('+');
  }

  static String _keyLabel(LogicalKey key) {
    final name = key.debugName;
    if (name.startsWith('key') && name.length == 4) {
      return name.substring(3).toUpperCase();
    }
    if (RegExp(r'^f\d+$').hasMatch(name)) {
      return name.toUpperCase();
    }
    return name;
  }
}

/// One host-supplied section in generated form help.
///
/// ```dart
/// const FormHelpSection(
///   title: 'Project shortcuts',
///   lines: ['Ctrl+N — new project'],
/// )
/// ```
final class FormHelpSection {
  const FormHelpSection({required this.title, this.lines = const []});

  /// Visible section title.
  final String title;

  /// Plain-text rows in presentation order.
  final List<String> lines;
}

/// The structural kind of a form using the shared interaction layer.
enum FormStructureKind { single, paginated, rotating }

/// Structural facts exposed to generated help and modal navigation.
///
/// ```dart
/// const FormStructureDescription(
///   kind: FormStructureKind.paginated,
///   fieldSetNames: ['Account', 'Review'],
///   activeFieldSetIndex: 1,
/// )
/// ```
final class FormStructureDescription {
  const FormStructureDescription({
    required this.kind,
    this.fieldSetNames = const [],
    this.activeFieldSetIndex = 0,
  });

  final FormStructureKind kind;
  final List<String> fieldSetNames;
  final int activeFieldSetIndex;

  /// Whether left/right have a structural target in navigation mode.
  bool get hasStructuralTarget => kind != FormStructureKind.single;

  /// The active field set name, when available.
  String? get activeFieldSetName {
    final index = activeFieldSetIndex;
    if (index < 0 || index >= fieldSetNames.length) {
      return null;
    }
    return fieldSetNames[index];
  }
}

/// Supplies structure-specific facts and navigation behavior to the shared
/// form interaction shell.
///
/// ```dart
/// FormStructureScope(
///   describe: () => const FormStructureDescription(
///     kind: FormStructureKind.paginated,
///     fieldSetNames: ['Account', 'Review'],
///   ),
///   navigateStructural: (delta) => true,
///   child: const Text('form body'),
/// )
/// ```
class FormStructureScope extends InheritedComponent {
  const FormStructureScope({
    super.key,
    required this.describe,
    required this.navigateStructural,
    required super.child,
  });

  /// Generates current structure facts. Help calls this when opened so the
  /// content reflects the live form rather than a stale cached description.
  final FormStructureDescription Function() describe;

  /// Attempts structural movement by the supplied delta. Returns true when the form has
  /// a structural target, even when movement is unavailable at a boundary or
  /// disabled by the form's own rules.
  final bool Function(int delta) navigateStructural;

  static FormStructureScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedComponentOfExactType<FormStructureScope>();
  }

  @override
  bool updateShouldNotify(FormStructureScope oldComponent) {
    return describe != oldComponent.describe ||
        navigateStructural != oldComponent.navigateStructural;
  }
}

/// Builds a form-owned modal editing surface.
typedef FormEditingSurfaceBuilder = Component Function(BuildContext context);

/// Internal hosting seam for field-owned modal editing surfaces.
///
/// This is intentionally narrow: participants may present one field-owned
/// editing surface at a time through the enclosing form interaction shell.
/// It is not a general-purpose application overlay controller.
final class FormEditingSurfaceHost {
  FormEditingSurfaceHost({required this.mutate});

  /// Applies a host mutation and schedules the owning shell rebuild.
  final void Function(void Function()) mutate;
  Object? _owner;
  FormEditingSurfaceBuilder? _builder;
  bool Function(KeyboardEvent event)? _handleKey;

  /// Whether a surface is currently registered.
  bool get hasSurface => _owner != null;

  /// Shows a surface for [owner]. Returns false when another owner is active.
  bool show({
    required Object owner,
    required FormEditingSurfaceBuilder builder,
    required bool Function(KeyboardEvent event) handleKey,
  }) {
    if (_owner != null && _owner != owner) {
      return false;
    }
    mutate(() {
      _owner = owner;
      _builder = builder;
      _handleKey = handleKey;
    });
    return true;
  }

  /// Releases [owner]'s surface, if active.
  void hide(Object owner) {
    if (_owner != owner) {
      return;
    }
    mutate(() {
      _owner = null;
      _builder = null;
      _handleKey = null;
    });
  }

  /// Rebuilds [owner]'s active surface after mouse-driven state changes.
  void refresh(Object owner) {
    if (_owner == owner) {
      mutate(() {});
    }
  }

  Component buildSurface(BuildContext context) {
    final builder = _builder;
    return builder == null ? const SizedBox.shrink() : builder(context);
  }

  /// Routes [event] to the active surface and schedules its visual update.
  void handleKey(KeyboardEvent event) {
    _handleKey?.call(event);
    mutate(() {});
  }
}

/// Provides the nearest form-owned editing surface host to field components.
class FormEditingSurfaceScope extends InheritedComponent {
  const FormEditingSurfaceScope({
    super.key,
    required this.host,
    required super.child,
  });

  /// The shell-owned host. Registration remains owner-token based.
  final FormEditingSurfaceHost host;

  /// Returns the nearest host, or null outside a form interaction shell.
  static FormEditingSurfaceHost? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedComponentOfExactType<FormEditingSurfaceScope>()
        ?.host;
  }

  @override
  bool updateShouldNotify(FormEditingSurfaceScope oldComponent) {
    return host != oldComponent.host;
  }
}

/// The fixed keyboard chord that opens or closes generated form help.
const FormKeyChord _helpChord = FormKeyChord(LogicalKey.f1);

/// Shared modal help and structural-navigation layer for all form types.
///
/// The shell uses a zero-sized pre-order key capture sibling while editing
/// behavior is active, so ordinary field keys continue to reach fields first.
/// Once navigation mode or help is active that capture consumes keys before
/// they can reach controls, which is what makes modal behavior safe for
/// controls that already own arrows or printable keys.
///
/// Form containers normally create this shell for you. Advanced custom
/// containers compose it explicitly:
///
/// ```dart
/// FormInteractionShell(
///   controller: FormController(),
///   navigationChord: const FormKeyChord(LogicalKey.keyN, ctrl: true),
///   vimNavigation: true,
///   leadingHelpSections: const [
///     FormHelpSection(title: 'Workflow', lines: ['Complete every field.']),
///   ],
///   trailingHelpSections: const [
///     FormHelpSection(title: 'Support', lines: ['See the runbook.']),
///   ],
///   fieldHelpHints: const {
///     'host': ['Use a fully qualified domain name'],
///   },
///   child: const Text('custom form body'),
/// )
/// ```
class FormInteractionShell extends StatefulComponent {
  const FormInteractionShell({
    super.key,
    required this.child,
    required this.controller,
    this.navigationChord = const FormKeyChord.ctrl(LogicalKey.keyX),
    this.vimNavigation = false,
    this.leadingHelpSections = const [],
    this.trailingHelpSections = const [],
    this.fieldHelpHints = const {},
  });

  /// The form content. It remains mounted beneath help.
  final Component child;

  /// The shared controller used for traversal, action activation, and field
  /// introspection.
  final FormController controller;

  /// Navigation-mode activation chord. Null disables modal navigation.
  final FormKeyChord? navigationChord;

  /// Whether the optional Vim navigation keymap is enabled.
  final bool vimNavigation;

  /// Host sections inserted before generated content.
  final List<FormHelpSection> leadingHelpSections;

  /// Host sections appended after generated content.
  final List<FormHelpSection> trailingHelpSections;

  /// Additional host-supplied hint lines keyed by field label.
  final Map<String, List<String>> fieldHelpHints;

  @override
  State<FormInteractionShell> createState() => _FormInteractionShellState();
}

class _FormInteractionShellState extends State<FormInteractionShell> {
  final _helpScrollController = ScrollController();
  late final _editingSurfaceHost = FormEditingSurfaceHost(
    mutate: (fn) {
      if (mounted) {
        setState(fn);
      }
    },
  );
  var _navigationMode = false;
  var _helpOpen = false;

  @override
  void dispose() {
    _helpScrollController.dispose();
    super.dispose();
  }

  bool _matches(FormKeyChord? chord, KeyboardEvent event) {
    return chord?.matches(event) ?? false;
  }

  void _openHelp() {
    if (_helpOpen) {
      return;
    }
    setState(() {
      _helpOpen = true;
    });
    _helpScrollController.jumpTo(0);
  }

  void _closeHelp() {
    if (!_helpOpen) {
      return;
    }
    setState(() {
      _helpOpen = false;
    });
  }

  void _enterNavigationMode() {
    if (component.navigationChord == null || _navigationMode) {
      return;
    }
    setState(() {
      _navigationMode = true;
    });
  }

  void _exitNavigationMode() {
    if (!_navigationMode) {
      return;
    }
    setState(() {
      _navigationMode = false;
    });
  }

  /// Pre-order capture. In ordinary editing mode only explicit activation
  /// chords are consumed; everything else falls through to the form subtree.
  bool _handleCaptureKey(KeyboardEvent event) {
    if (_matches(_helpChord, event)) {
      if (_helpOpen) {
        _closeHelp();
      } else {
        _openHelp();
      }
      return true;
    }

    if (_helpOpen) {
      return _handleHelpKey(event);
    }

    if (_editingSurfaceHost.hasSurface) {
      _editingSurfaceHost.handleKey(event);
      return true;
    }

    if (!_navigationMode) {
      if (!component.controller.focusedParticipantCapturesInput &&
          _matches(component.navigationChord, event)) {
        _enterNavigationMode();
        return true;
      }
      return false;
    }

    if (_matches(component.navigationChord, event) ||
        event.logicalKey == LogicalKey.escape ||
        (component.vimNavigation && event.logicalKey == LogicalKey.keyI)) {
      _exitNavigationMode();
      return true;
    }

    if (event.character == '?') {
      _openHelp();
      return true;
    }

    final structure = FormStructureScope.maybeOf(context);
    final overflowCoordinator = FormOverflowScope.maybeOf(context)?.coordinator;
    final key = event.logicalKey;
    if (key == LogicalKey.arrowLeft ||
        (component.vimNavigation && key == LogicalKey.keyH)) {
      structure?.navigateStructural(-1);
      return true;
    }
    if (key == LogicalKey.arrowRight ||
        (component.vimNavigation && key == LogicalKey.keyL)) {
      structure?.navigateStructural(1);
      return true;
    }
    if (key == LogicalKey.pageUp) {
      overflowCoordinator?.pageUp();
      return true;
    }
    if (key == LogicalKey.pageDown) {
      overflowCoordinator?.pageDown();
      return true;
    }
    if (key == LogicalKey.home) {
      overflowCoordinator?.scrollToStart();
      return true;
    }
    if (key == LogicalKey.end) {
      overflowCoordinator?.scrollToEnd();
      return true;
    }
    if (key == LogicalKey.arrowUp ||
        (component.vimNavigation && key == LogicalKey.keyK)) {
      component.controller.moveFocus(-1);
      return true;
    }
    if (key == LogicalKey.arrowDown ||
        (component.vimNavigation && key == LogicalKey.keyJ)) {
      component.controller.moveFocus(1);
      return true;
    }
    if (key == LogicalKey.enter || key == LogicalKey.space) {
      component.controller.activateFocusedAction();
      return true;
    }
    if (key == LogicalKey.tab) {
      component.controller.moveFocus(event.isShiftPressed ? -1 : 1);
      return true;
    }

    // Navigation mode is modal for printable editing input. Other unhandled
    // control chords may continue bubbling to application-level key bindings.
    return event.character != null;
  }

  bool _handleHelpKey(KeyboardEvent event) {
    final key = event.logicalKey;
    if (key == LogicalKey.escape ||
        key == LogicalKey.enter ||
        key == LogicalKey.space ||
        (component.vimNavigation && key == LogicalKey.keyQ)) {
      _closeHelp();
      return true;
    }
    if (key == LogicalKey.arrowUp) {
      _helpScrollController.scrollUp(1);
      return true;
    }
    if (key == LogicalKey.arrowDown) {
      _helpScrollController.scrollDown(1);
      return true;
    }
    if (key == LogicalKey.pageUp) {
      _helpScrollController.scrollUp(_helpScrollController.viewportDimension);
      return true;
    }
    if (key == LogicalKey.pageDown) {
      _helpScrollController.scrollDown(_helpScrollController.viewportDimension);
      return true;
    }
    if (key == LogicalKey.home) {
      _helpScrollController.jumpTo(0);
      return true;
    }
    if (key == LogicalKey.end) {
      _helpScrollController.jumpTo(_helpScrollController.maxScrollExtent);
      return true;
    }
    return true;
  }

  /// Parent bubble handler. Escape reaches this point only after the focused
  /// control and the form root have declined it, satisfying the Vim-mode
  /// control-first rule.
  bool _handleBubbledKey(KeyboardEvent event) {
    if (!_helpOpen &&
        !_navigationMode &&
        component.vimNavigation &&
        component.navigationChord != null &&
        event.logicalKey == LogicalKey.escape) {
      _enterNavigationMode();
      return true;
    }
    return false;
  }

  Component _sectionText(
    TuiThemeData theme,
    String title,
    Iterable<String> lines,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(color: theme.secondary, fontWeight: FontWeight.bold),
        ),
        for (final line in lines)
          Text(
            line,
            style: TextStyle(color: theme.onBackground),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        const SizedBox(height: 1),
      ],
    );
  }

  Iterable<Component> _generatedHelpSections(TuiThemeData theme) sync* {
    final structureScope = FormStructureScope.maybeOf(context);
    final structure =
        structureScope?.describe() ??
        const FormStructureDescription(kind: FormStructureKind.single);
    final navigationChord = component.navigationChord;

    yield _sectionText(theme, 'Modes and traversal', [
      'Editing mode is the default; focused controls keep their normal keys.',
      if (navigationChord != null)
        '${navigationChord.label} enters navigation mode; Escape exits it.',
      if (component.vimNavigation)
        'Vim navigation: h/l move structurally, j/k move focus, i edits.',
      'Tab and Shift+Tab move focus forward and backward.',
      'Enter or Space activates a focused action.',
      '${_helpChord.label} opens or closes help.',
      'Escape or the Close action dismisses help.',
    ]);

    switch (structure.kind) {
      case FormStructureKind.single:
        yield _sectionText(theme, 'Form structure', [
          'This is a single form. Left and Right have no structural target.',
          'Submit emits the current answers once as a label-keyed map.',
        ]);
      case FormStructureKind.paginated:
        yield _sectionText(theme, 'Field sets and navigation', [
          'Left/Right move to the previous/next field set without wrapping.',
          'Back and Next move one set at a time; moves preserve answers.',
          'Submit is available on the final set and includes every set.',
        ]);
      case FormStructureKind.rotating:
        yield _sectionText(theme, 'Field sets and navigation', [
          'Name actions switch directly; field sets are independent forms.',
          'Navigation mode Left/Right rotate field sets with wrapping.',
          'Switching field sets discards the outgoing field set state.',
          'Submit emits only the active field set as a RotatingFormSubmission.',
          for (var i = 0; i < structure.fieldSetNames.length; i++)
            '${i == structure.activeFieldSetIndex ? AsciiChrome.focusMarker(context) : ' '} ${structure.fieldSetNames[i]}',
        ]);
    }

    final views = component.controller.fieldViews;
    if (structure.kind == FormStructureKind.paginated) {
      for (var set = 0; set < structure.fieldSetNames.length; set++) {
        final setViews = views.where((view) => view.fieldSetIndex == set);
        yield _sectionText(
          theme,
          'Field set ${set + 1}: ${structure.fieldSetNames[set]}',
          _fieldLines(setViews),
        );
      }
    } else {
      final title = structure.kind == FormStructureKind.rotating
          ? 'Fields in active field set: ${structure.activeFieldSetName ?? 'unknown'}'
          : 'Fields';
      yield _sectionText(theme, title, _fieldLines(views));
    }
  }

  Iterable<String> _fieldLines(Iterable<FormFieldView> views) sync* {
    if (views.isEmpty) {
      yield '  (no mounted fields)';
      return;
    }
    final separator = AsciiChrome.generatedText(
      context,
      compatibility: ' — ',
      ascii: ' - ',
    );
    for (final view in views) {
      final description = view.description;
      yield '  ${view.label}$separator${view.controlKind}${description == null ? '' : '$separator$description'}';
      for (final help in view.keyHelp) {
        yield '    ${help.key}: ${help.description}';
      }
      for (final hint
          in component.fieldHelpHints[view.label] ?? const <String>[]) {
        yield '    hint: $hint';
      }
    }
  }

  Component _helpSurface(BuildContext context) {
    final theme = TuiTheme.of(context);
    return Container(
      color: theme.background,
      padding: const EdgeInsets.all(1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Form help',
            style: TextStyle(color: theme.primary, fontWeight: FontWeight.bold),
          ),
          Text(
            'Scroll with Up/Down, PageUp/PageDown, Home/End.',
            style: TextStyle(color: theme.outline),
          ),
          const SizedBox(height: 1),
          Expanded(
            child: SingleChildScrollView(
              controller: _helpScrollController,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final section in component.leadingHelpSections)
                    _sectionText(theme, section.title, section.lines),
                  ..._generatedHelpSections(theme),
                  for (final section in component.trailingHelpSections)
                    _sectionText(theme, section.title, section.lines),
                ],
              ),
            ),
          ),
          GestureDetector(
            onTap: _closeHelp,
            child: Text(
              AsciiChrome.actionLabel(context, 'Close'),
              style: TextStyle(
                color: theme.onPrimary,
                backgroundColor: theme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Component _modeIndicator(BuildContext context) {
    final theme = TuiTheme.of(context);
    final separator = AsciiChrome.generatedText(
      context,
      compatibility: ' — ',
      ascii: ' - ',
    );
    return Container(
      color: theme.primary,
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Text(
        'NAV MODE${separator}Esc editing${separator}F1/? help',
        style: TextStyle(
          color: theme.onPrimary,
          backgroundColor: theme.primary,
          fontWeight: FontWeight.bold,
        ),
        maxLines: 1,
      ),
    );
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    return FormEditingSurfaceScope(
      host: _editingSurfaceHost,
      child: Focusable(
        focused: true,
        onKeyEvent: _handleBubbledKey,
        child: Stack(
          fit: StackFit.loose,
          children: [
            Focusable(
              focused: true,
              onKeyEvent: _handleCaptureKey,
              child: const SizedBox.shrink(),
            ),
            component.child,
            if (_editingSurfaceHost.hasSurface)
              Positioned.fill(
                child: MouseRegion(
                  child: Container(
                    color: theme.background,
                    child: _editingSurfaceHost.buildSurface(context),
                  ),
                ),
              ),
            if (_navigationMode && !_helpOpen)
              Positioned(bottom: 0, right: 0, child: _modeIndicator(context)),
            if (_helpOpen) Positioned.fill(child: _helpSurface(context)),
          ],
        ),
      ),
    );
  }
}
