import 'dart:math' as math;

import 'package:nocterm/nocterm.dart';
// TerminalCanvas and RenderObjectElement are render-object infrastructure
// used by the generated-help viewport rather than public API.
// ignore: implementation_imports
import 'package:nocterm/src/framework/terminal_canvas.dart';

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
///   child: const Text('custom form body'),
/// )
/// ```
///
/// Generated help content is owned by the fields and the fixed form-shell
/// reference; applications contribute field-specific prose only through
/// each field's `explanation` constructor parameter.
class FormInteractionShell extends StatefulComponent {
  const FormInteractionShell({
    super.key,
    required this.child,
    required this.controller,
    this.navigationChord = const FormKeyChord.ctrl(LogicalKey.keyX),
    this.vimNavigation = false,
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
  _HelpSnapshot? _helpSnapshot;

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
      _helpSnapshot = _captureHelpSnapshot();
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
      _helpSnapshot = null;
    });
  }

  /// Captures the focused field label and the generated-help content once,
  /// when help opens. Resizing may reflow this snapshot but never re-reads
  /// live control state while the surface remains open.
  _HelpSnapshot _captureHelpSnapshot() {
    final structureScope = FormStructureScope.maybeOf(context);
    final structure =
        structureScope?.describe() ??
        const FormStructureDescription(kind: FormStructureKind.single);
    final views = component.controller.fieldViews;
    final focusedLabel = component.controller.focusedFieldLabel;
    final groups = <_HelpFieldGroup>[];
    if (structure.kind == FormStructureKind.paginated) {
      for (var set = 0; set < structure.fieldSetNames.length; set++) {
        groups.add(
          _HelpFieldGroup(
            title: structure.fieldSetNames[set],
            showHeading: true,
            entries: [
              for (final view in views)
                if (view.fieldSetIndex == set)
                  _HelpFieldEntry(
                    label: view.label,
                    controlKind: view.controlKind,
                    help: view.fieldHelp,
                  ),
            ],
          ),
        );
      }
    } else {
      groups.add(
        _HelpFieldGroup(
          title: structure.kind == FormStructureKind.rotating
              ? structure.activeFieldSetName
              : null,
          showHeading: structure.kind == FormStructureKind.rotating,
          entries: [
            for (final view in views)
              _HelpFieldEntry(
                label: view.label,
                controlKind: view.controlKind,
                help: view.fieldHelp,
              ),
          ],
        ),
      );
    }
    return _HelpSnapshot(
      structure: structure,
      navigationChord: component.navigationChord,
      vimNavigation: component.vimNavigation,
      groups: groups,
      focusedLabel: focusedLabel,
      dash: AsciiChrome.generatedText(
        context,
        compatibility: ' — ',
        ascii: ' - ',
      ),
      focusMarker: AsciiChrome.focusMarker(context),
    );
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

  Component _helpSurface(BuildContext context) {
    final snapshot = _helpSnapshot;
    if (snapshot == null) {
      return const SizedBox.shrink();
    }
    final theme = TuiTheme.of(context);
    return _HelpSurface(
      snapshot: snapshot,
      controller: _helpScrollController,
      theme: theme,
      onClose: _closeHelp,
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

/// One captured field entry in generated help.
final class _HelpFieldEntry {
  const _HelpFieldEntry({
    required this.label,
    required this.controlKind,
    required this.help,
  });

  final String label;
  final String controlKind;
  final FormFieldHelp help;
}

/// One captured group of field entries. Single forms use one untitled group;
/// paginated forms use one titled group per field set; rotating forms use
/// one titled group for the active mounted field set only.
final class _HelpFieldGroup {
  const _HelpFieldGroup({
    required this.title,
    required this.entries,
    this.showHeading = false,
  });

  final String? title;
  final List<_HelpFieldEntry> entries;
  final bool showHeading;
}

/// The stable generated-help content captured when F1 opens the surface.
final class _HelpSnapshot {
  const _HelpSnapshot({
    required this.structure,
    required this.navigationChord,
    required this.vimNavigation,
    required this.groups,
    required this.focusedLabel,
    required this.dash,
    required this.focusMarker,
  });

  final FormStructureDescription structure;
  final FormKeyChord? navigationChord;
  final bool vimNavigation;
  final List<_HelpFieldGroup> groups;
  final String? focusedLabel;
  final String dash;
  final String focusMarker;
}

const _helpHeading = 'Form help';

/// The fixed, single-column generated-help surface.
///
/// The surface owns a fixed header, a vertically scrolling body of
/// addressable entries, and a pinned Close action. Text wraps to the
/// allocated width; after every layout the captured focused field entry is
/// re-aligned near the top of the viewport, clamped naturally at the end.
class _HelpSurface extends StatefulComponent {
  const _HelpSurface({
    required this.snapshot,
    required this.controller,
    required this.theme,
    required this.onClose,
  });

  final _HelpSnapshot snapshot;
  final ScrollController controller;
  final TuiThemeData theme;
  final VoidCallback onClose;

  @override
  State<_HelpSurface> createState() => _HelpSurfaceState();
}

class _HelpSurfaceState extends State<_HelpSurface> {
  final _entryKeys = <String, GlobalKey>{};

  GlobalKey _keyFor(String label) =>
      _entryKeys.putIfAbsent(label, () => GlobalKey(debugLabel: label));

  _HelpSnapshot get snapshot => component.snapshot;

  @override
  Component build(BuildContext context) {
    final theme = component.theme;
    final controller = component.controller;
    final onClose = component.onClose;
    return Container(
      color: theme.background,
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _helpHeading,
            style: TextStyle(color: theme.primary, fontWeight: FontWeight.bold),
            maxLines: 1,
            overflow: TextOverflow.clip,
          ),
          Text(
            'Scroll: Up/Down, PageUp/PageDown, Home/End${snapshot.dash}'
            'Esc, Enter, Space, or Close dismisses help.',
            style: TextStyle(color: theme.outline),
          ),
          const SizedBox(height: 1),
          Expanded(
            child: _HelpViewport(
              controller: controller,
              entries: _entries(theme),
              entryKeys: _entryKeys,
              targetLabel: _targetLabel(),
            ),
          ),
          GestureDetector(
            onTap: onClose,
            child: Text(
              AsciiChrome.actionLabel(context, 'Close'),
              style: TextStyle(
                color: theme.onPrimary,
                backgroundColor: theme.primary,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }

  /// The label of the entry that must be revealed near the top of the
  /// viewport, or null to start at the top.
  String? _targetLabel() {
    final focused = snapshot.focusedLabel;
    if (focused == null) {
      return null;
    }
    for (final group in snapshot.groups) {
      for (final entry in group.entries) {
        if (entry.label == focused) {
          return entry.label;
        }
      }
    }
    return null;
  }

  List<Component> _entries(TuiThemeData theme) {
    final dash = snapshot.dash;
    final focusedLabel = snapshot.focusedLabel;
    final components = <Component>[];
    for (final group in snapshot.groups) {
      if (group.showHeading && group.title != null) {
        components.add(
          Text(
            'Field set: ${group.title}',
            style: TextStyle(
              color: theme.secondary,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
        components.add(const SizedBox(height: 1));
      }
      if (group.entries.isEmpty) {
        components.add(
          Text(
            'No fields are mounted here.',
            style: TextStyle(color: theme.outline),
          ),
        );
        components.add(const SizedBox(height: 1));
      }
      for (final entry in group.entries) {
        components.add(
          _HelpEntry(
            key: _keyFor(entry.label),
            marker: entry.label == focusedLabel ? snapshot.focusMarker : ' ',
            entry: entry,
            dash: dash,
            theme: theme,
          ),
        );
        components.add(const SizedBox(height: 1));
      }
    }
    components.add(
      _ShellReference(snapshot: snapshot, dash: dash, theme: theme),
    );
    return components;
  }
}

/// One field entry: a stable heading followed by the Explanation and Keys
/// slots. Empty slots are omitted rather than rendered as blank headings.
class _HelpEntry extends StatelessComponent {
  const _HelpEntry({
    super.key,
    required this.marker,
    required this.entry,
    required this.dash,
    required this.theme,
  });

  final String marker;
  final _HelpFieldEntry entry;
  final String dash;
  final TuiThemeData theme;

  @override
  Component build(BuildContext context) {
    final explanation = entry.help.explanation.trim();
    final keys = entry.help.keys;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$marker ${entry.label}$dash${entry.controlKind}',
          style: TextStyle(
            color: theme.onBackground,
            fontWeight: FontWeight.bold,
          ),
        ),
        if (explanation.isNotEmpty) ...[
          const SizedBox(height: 1),
          Text(
            'Explanation',
            style: TextStyle(
              color: theme.secondary,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(explanation, style: TextStyle(color: theme.onBackground)),
        ],
        if (keys.isNotEmpty) ...[
          const SizedBox(height: 1),
          Text(
            'Keys',
            style: TextStyle(
              color: theme.secondary,
              fontWeight: FontWeight.bold,
            ),
          ),
          for (final key in keys)
            Text(
              '${key.key}$dash${key.description}',
              style: TextStyle(color: theme.onBackground),
            ),
        ],
      ],
    );
  }
}

/// The fixed form-shell reference shown after every field entry.
class _ShellReference extends StatelessComponent {
  const _ShellReference({
    required this.snapshot,
    required this.dash,
    required this.theme,
  });

  final _HelpSnapshot snapshot;
  final String dash;
  final TuiThemeData theme;

  @override
  Component build(BuildContext context) {
    final structure = snapshot.structure;
    final navigationChord = snapshot.navigationChord;
    final modeLines = <String>[
      'Editing mode is the default; focused controls keep their normal keys.',
      if (navigationChord != null)
        '${navigationChord.label} enters navigation mode; Escape exits it.',
      if (snapshot.vimNavigation)
        'Vim navigation: h/l move structurally, j/k move focus, i edits.',
      'Tab and Shift+Tab move focus forward and backward.',
      'Enter or Space activates a focused action.',
      'F1 opens or closes help.',
      'Escape or the Close action dismisses help.',
    ];
    final structureLines = switch (structure.kind) {
      FormStructureKind.single => <String>[
        'This is a single form. Left and Right have no structural target.',
        'Submit emits the current answers once as a label-keyed map.',
      ],
      FormStructureKind.paginated => <String>[
        'Left/Right move to the previous/next field set without wrapping.',
        'Back and Next move one set at a time; moves preserve answers.',
        'Submit is available on the final set and includes every set.',
      ],
      FormStructureKind.rotating => <String>[
        'Name actions switch directly; field sets are independent forms.',
        'Navigation mode Left/Right rotate field sets with wrapping.',
        'Switching field sets discards the outgoing field set state.',
        'Submit emits only the active field set as a RotatingFormSubmission.',
      ],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _referenceSection('Modes and traversal', modeLines),
        _referenceSection('Form structure', structureLines),
      ],
    );
  }

  Component _referenceSection(String title, List<String> lines) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(color: theme.secondary, fontWeight: FontWeight.bold),
        ),
        for (final line in lines)
          Text(line, style: TextStyle(color: theme.onBackground)),
        const SizedBox(height: 1),
      ],
    );
  }
}

/// Scrollable, wrapping help body that anchors the captured focused field
/// entry near the top of its viewport whenever layout changes.
class _HelpViewport extends StatelessComponent {
  const _HelpViewport({
    required this.controller,
    required this.entries,
    required this.entryKeys,
    required this.targetLabel,
  });

  final ScrollController controller;
  final List<Component> entries;
  final Map<String, GlobalKey> entryKeys;
  final String? targetLabel;

  @override
  Component build(BuildContext context) {
    return MouseRegion(
      onHover: (event) {
        if (event.button == MouseButton.wheelUp) {
          controller.scrollUp(3);
        } else if (event.button == MouseButton.wheelDown) {
          controller.scrollDown(3);
        }
      },
      child: _HelpViewportRenderComponent(
        controller: controller,
        targetLabel: targetLabel,
        entryKeys: entryKeys,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: entries,
        ),
      ),
    );
  }
}

class _HelpViewportRenderComponent extends SingleChildRenderObjectComponent {
  const _HelpViewportRenderComponent({
    required this.controller,
    required this.targetLabel,
    required this.entryKeys,
    required super.child,
  });

  final ScrollController controller;
  final String? targetLabel;
  final Map<String, GlobalKey> entryKeys;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return RenderHelpViewport(
      controller: controller,
      targetLabel: targetLabel,
      entryKeys: entryKeys,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    RenderHelpViewport renderObject,
  ) {
    renderObject
      ..controller = controller
      ..targetLabel = targetLabel
      ..entryKeys = entryKeys;
  }
}

/// Render object implementing the single-column scrolling help viewport.
///
/// It measures the wrapped content at the allocated width, clips it to the
/// available height, paints it at the controller's scroll offset, and
/// anchors the target entry's heading to the top of the viewport (clamped
/// to the scrollable extent) after every layout.
class RenderHelpViewport extends RenderObject
    with RenderObjectWithChildMixin<RenderObject> {
  RenderHelpViewport({
    required ScrollController controller,
    required this.targetLabel,
    required this.entryKeys,
  }) {
    _controller = controller..addListener(_handleScrollUpdate);
  }

  late ScrollController _controller;
  ScrollController get controller => _controller;
  set controller(ScrollController value) {
    if (identical(_controller, value)) {
      return;
    }
    _controller.removeListener(_handleScrollUpdate);
    _controller = value..addListener(_handleScrollUpdate);
    markNeedsLayout();
  }

  /// Label of the entry to anchor near the top of the viewport, or null.
  String? targetLabel;

  /// Keys of the entries in the current build, by label.
  Map<String, GlobalKey> entryKeys;

  var _contentHeight = 0.0;
  var _viewportHeight = 0.0;
  String? _appliedTargetLabel;
  var _hasAppliedTarget = false;
  Size? _lastLayoutSize;
  double? _lastContentHeight;

  void _handleScrollUpdate() {
    markNeedsPaint();
  }

  @override
  void dispose() {
    _controller.removeListener(_handleScrollUpdate);
    super.dispose();
  }

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! BoxParentData) {
      child.parentData = BoxParentData();
    }
  }

  @override
  void performLayout() {
    final child = this.child;
    final maxWidth = constraints.maxWidth;
    final maxHeight = constraints.maxHeight;
    if (child == null) {
      size = constraints.constrain(Size.zero);
      _viewportHeight = size.height;
      _contentHeight = 0;
      _updateMetrics();
      return;
    }

    child.layout(
      BoxConstraints(
        minWidth: 0,
        maxWidth: maxWidth,
        minHeight: 0,
        maxHeight: double.infinity,
      ),
      parentUsesSize: true,
    );
    _contentHeight = child.size.height;
    _viewportHeight = maxHeight.isFinite ? maxHeight : _contentHeight;
    size = constraints.constrain(Size(maxWidth, _viewportHeight));
    _viewportHeight = size.height;
    _updateMetrics();

    // Reflow may change wrapped heights; re-anchor whenever the allocated
    // region, the wrapped content, or the target changes.
    final layoutSize = Size(_viewportHeight, size.width);
    final geometryChanged =
        layoutSize != _lastLayoutSize || _contentHeight != _lastContentHeight;
    final reflowed = _lastLayoutSize != null && geometryChanged;
    _lastLayoutSize = layoutSize;
    _lastContentHeight = _contentHeight;
    if (!_hasAppliedTarget || targetLabel != _appliedTargetLabel) {
      _hasAppliedTarget = true;
      _appliedTargetLabel = targetLabel;
      _anchorTarget();
    } else if (reflowed && targetLabel != null) {
      // Recompute the anchor against the new wrapping and viewport, clamped
      // to the current scrollable extent. With no field target the user's
      // scroll position is preserved across reflow.
      _anchorTarget();
    }
  }

  void _updateMetrics() {
    _controller.updateMetrics(
      minScrollExtent: 0,
      maxScrollExtent: math.max(0.0, _contentHeight - _viewportHeight),
      viewportDimension: _viewportHeight,
    );
  }

  void _anchorTarget() {
    final label = targetLabel;
    if (label == null) {
      _controller.jumpTo(0);
      return;
    }
    final offset = _measureEntryOffset(label);
    _controller.jumpTo(offset ?? 0);
  }

  /// The vertical offset of the entry with [label] in the unscrolled
  /// content coordinate space, or null when it is not mounted.
  double? _measureEntryOffset(String label) {
    final context = entryKeys[label]?.currentContext;
    if (context is! Element) {
      return null;
    }
    final renderObject = _firstRenderObject(context);
    if (renderObject == null) {
      return null;
    }
    var offset = 0.0;
    RenderObject? current = renderObject;
    while (current != null && !identical(current, this)) {
      final parent = current.parent;
      if (parent is RenderPadding) {
        offset += parent.padding.top;
      } else {
        final parentData = current.parentData;
        if (parentData is BoxParentData) {
          offset += parentData.offset.dy;
        }
      }
      current = parent;
    }
    if (!identical(current, this)) {
      return null;
    }
    return offset;
  }

  /// The render object produced by [element] or, for composite elements, its
  /// first descendant render object.
  static RenderObject? _firstRenderObject(Element element) {
    if (element is RenderObjectElement) {
      return element.renderObject;
    }
    RenderObject? found;
    void visit(Element child) {
      if (found != null) {
        return;
      }
      found = _firstRenderObject(child);
    }

    element.visitChildren(visit);
    return found;
  }

  @override
  void paint(TerminalCanvas canvas, Offset offset) {
    super.paint(canvas, offset);
    final child = this.child;
    if (child == null) {
      return;
    }
    final clip = canvas.clip(
      Rect.fromLTWH(offset.dx, offset.dy, size.width, size.height),
    );
    child.paintWithContext(clip, Offset(0, -_controller.offset));
  }

  @override
  bool hitTestChildren(HitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) {
      return false;
    }
    return child.hitTest(
      result,
      position: Offset(position.dx, position.dy + _controller.offset),
    );
  }
}
