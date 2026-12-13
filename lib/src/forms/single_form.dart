import 'package:nocterm/nocterm.dart';

import '../ascii/ascii_chrome.dart';
import '../ascii/ascii_treatments.dart';
import '../core/form_action.dart';
import '../core/form_controller.dart';
import '../core/form_field.dart';
import '../core/form_help_hint.dart';
import '../core/form_interaction.dart';
import '../core/form_layout.dart';
import '../core/form_overflow.dart';
import '../core/form_scope.dart';

/// The horizontal extent of a [SingleForm] within the available width.
typedef SingleFormWidth = FormWidth;

/// The fixed arrangement of a [SingleForm]'s title/help chrome, body, and
/// Submit action.
///
/// The values intentionally mirror the structural theme choices available
/// to rotating forms. A structural theme selects arrangement only; colors
/// come from the ambient [TuiThemeData].
enum SingleFormStructureTheme {
  /// A low-emphasis canvas treatment with dividers around the body.
  minimal,

  /// A contained rounded-card treatment on the theme surface.
  cardShell,

  /// A dialog-like double border with centered title and Submit action.
  modalFrame,

  /// A primary title band above the body and a surface action band below.
  inverseBands,
}

/// A form that presents all of its field components together in one body.
///
/// A single form is composition plus aggregation: it arranges sibling
/// field components in deterministic order, provides Tab/Shift+Tab focus
/// traversal through the visible fields and actions, and emits one fixed
/// label-keyed map when the user activates Submit. It has no field set model
/// and no validation gate: the consuming application decides what the
/// emitted values mean and what happens next.
///
/// Continuity means one shared mounted editing session, focus traversal,
/// ownership boundary, and submission context; it does not promise
/// simultaneous visibility of every child. When the ordinary inline body is
/// an overflowing body, the form automatically clips it in a scrollable body
/// region with focus-following scroll and keeps the shell-provided Submit in
/// a pinned submit region.
///
/// ### Basic usage
///
/// ```dart
/// SingleForm(
///   onSubmit: (values) => print(values),
///   children: const [
///     TextInput(label: 'name'),
///     TextInput(label: 'email'),
///   ],
/// );
/// ```
///
/// ### Custom submit button (`submitLabel`)
///
/// Use [submitLabel] to match the action to the workflow instead of the
/// default `'Submit'`:
///
/// ```dart
/// SingleForm(
///   submitLabel: 'Create project',
///   onSubmit: (values) => print(values),
///   children: const [
///     TextInput(label: 'project name'),
///   ],
/// );
/// ```
///
/// ### Structure and width
///
/// Use [title], [structureTheme], and [width] to select the same family of
/// structural arrangements offered by rotating forms:
///
/// ```dart
/// SingleForm(
///   title: 'Project setup',
///   width: SingleFormWidth.wide,
///   structureTheme: SingleFormStructureTheme.cardShell,
///   onSubmit: (values) => print(values),
///   children: const [
///     TextInput(label: 'project name'),
///   ],
/// );
/// ```
///
/// ### External coordination (`controller`)
///
/// Supply a [FormController] via [controller] when the parent needs to read
/// a live snapshot before submit or drive focus programmatically:
///
/// ```dart
/// final controller = FormController();
///
/// SingleForm(
///   controller: controller,
///   onSubmit: (values) => print(values),
///   children: const [
///     TextInput(label: 'host'),
///     IntegerField(label: 'port', initialValue: 8080),
///   ],
/// );
/// ```
class SingleForm extends StatefulComponent {
  const SingleForm({
    super.key,
    required this.children,
    required this.onSubmit,
    this.submitLabel = 'Submit',
    this.controller,
    this.title,
    this.width = SingleFormWidth.full,
    this.structureTheme = SingleFormStructureTheme.minimal,
    this.layout = const FormLayout(),
    this.navigationChord = const FormKeyChord.ctrl(LogicalKey.keyX),
    this.vimNavigation = false,
    this.leadingHelpSections = const [],
    this.trailingHelpSections = const [],
    this.fieldHelpHints = const {},
  });

  /// The form body, typically field components in display order.
  final List<Component> children;

  /// Called with the fixed label-keyed submission map when Submit is
  /// activated. Validation, side effects, and closing behavior belong to
  /// the consuming application.
  final void Function(Map<String, Object?> values) onSubmit;

  /// The visible label of the submit action.
  final String submitLabel;

  /// An externally owned controller. When omitted the form creates and
  /// owns one. Supply one to inspect focus or drive the form externally.
  final FormController? controller;

  /// Optional form title shown in structural chrome.
  ///
  /// Modal frames place the title in the border; other structural themes
  /// place it in the top chrome row or band.
  final String? title;

  /// The horizontal extent of the form within the available width.
  final SingleFormWidth width;

  /// The structural arrangement of title/help chrome, body, and Submit.
  final SingleFormStructureTheme structureTheme;

  /// Body arrangement and Submit alignment for this form.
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
  State<SingleForm> createState() => _SingleFormState();
}

class _SingleFormState extends State<SingleForm> {
  /// Restrained Night Owl brand chrome for existing title/header surfaces.
  ///
  /// The branding is Noctua-owned strict-ASCII chrome. It is only placed on
  /// title or header surfaces that already exist in the structural
  /// arrangement; it never creates a new title surface.
  static const String _nightOwlBranding = '(o o) NOCTUA';

  late final FormController _controller =
      component.controller ?? FormController();
  late final FormOverflowScrollCoordinator _overflowCoordinator =
      FormOverflowScrollCoordinator();

  @override
  void initState() {
    super.initState();
    validateUniqueFormFieldLabels(component.children);
  }

  @override
  void dispose() {
    _overflowCoordinator.dispose();
    super.dispose();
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

  Component _submitRegion(
    FormActionSurface surface, {
    MainAxisAlignment? defaultAlignment,
  }) {
    final action = FormAction(
      label: component.submitLabel,
      primary: true,
      surface: surface,
      onActivated: _submit,
    );
    final alignment = component.layout.actionAlignment ?? defaultAlignment;
    if (alignment == null) {
      return Row(children: [action]);
    }
    return Row(mainAxisAlignment: alignment, children: [action]);
  }

  Component _titleBar(
    TuiThemeData theme, {
    required FormActionSurface surface,
    bool onAccentBand = false,
    bool includeTitle = true,
    bool nightOwl = false,
  }) {
    final foreground = onAccentBand
        ? theme.onPrimary
        : surface == FormActionSurface.surface
        ? theme.onSurface
        : theme.onBackground;
    final title = includeTitle ? component.title : null;
    return Row(
      children: [
        if (nightOwl) ...[
          Text(
            _nightOwlBranding,
            style: TextStyle(
              color: foreground,
              backgroundColor: onAccentBand ? theme.primary : null,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
          ),
          const SizedBox(width: 1),
        ],
        if (title != null)
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: foreground,
                backgroundColor: onAccentBand ? theme.primary : null,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          )
        else
          const Spacer(),
        FormHelpHint(onAccentBand: onAccentBand),
      ],
    );
  }

  Component _bodyArea(bool boundedHeight, {Component? trailing}) {
    final content = FormOverflowBody(
      coordinator: _overflowCoordinator,
      pinnedTrailingExtent: trailing == null
          ? 0
          : shellSubmitActionRowHeight + component.layout.padding.bottom,
      hasDirectVerticalFlex: formChildrenHaveDirectVerticalFlex(
        component.children,
      ),
      child: FormBodyLayout(
        layout: component.layout,
        children: component.children,
        trailing: trailing,
      ),
    );
    if (!boundedHeight) {
      return content;
    }
    return Expanded(
      child: SizedBox(width: double.infinity, child: content),
    );
  }

  Component _minimal(
    TuiThemeData theme,
    bool boundedHeight,
    AsciiChrome? ascii,
    bool nightOwl,
  ) {
    final topRule = asciiShellDivider(ascii, color: theme.outline);
    final bottomRule = asciiShellDivider(ascii, color: theme.outline);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: _titleBar(
            theme,
            surface: FormActionSurface.canvas,
            nightOwl: nightOwl,
          ),
        ),
        topRule,
        _bodyArea(
          boundedHeight,
          trailing: _submitRegion(FormActionSurface.canvas),
        ),
        bottomRule,
      ],
    );
  }

  Component _cardShell(
    TuiThemeData theme,
    bool boundedHeight,
    AsciiChrome? ascii,
    bool nightOwl,
  ) {
    final topRule = asciiShellDivider(ascii, color: theme.outlineVariant);
    final bottomRule = asciiShellDivider(ascii, color: theme.outlineVariant);
    final inner = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 1),
        _titleBar(
          theme,
          surface: FormActionSurface.surface,
          nightOwl: nightOwl,
        ),
        topRule,
        _bodyArea(
          boundedHeight,
          trailing: _submitRegion(FormActionSurface.surface),
        ),
        bottomRule,
        const SizedBox(height: 1),
      ],
    );
    final Component framed = ascii == null
        ? Container(
            decoration: BoxDecoration(
              color: theme.surface,
              border: BoxBorder.all(
                color: theme.outline,
                style: BoxBorderStyle.rounded,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: inner,
          )
        : ascii.shellFrame(
            color: theme.outline,
            backgroundColor: theme.surface,
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: inner,
          );
    return Padding(padding: const EdgeInsets.all(1), child: framed);
  }

  Component _modalFrame(
    TuiThemeData theme,
    bool boundedHeight,
    AsciiChrome? ascii,
    bool nightOwl,
  ) {
    final title = component.title;
    final topRule = asciiShellDivider(
      ascii,
      color: theme.outlineVariant,
      doubleRule: true,
    );
    final bottomRule = asciiShellDivider(
      ascii,
      color: theme.outlineVariant,
      doubleRule: true,
    );
    final inner = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 1),
        _titleBar(
          theme,
          surface: FormActionSurface.surface,
          includeTitle: false,
        ),
        topRule,
        _bodyArea(
          boundedHeight,
          trailing: _submitRegion(
            FormActionSurface.surface,
            defaultAlignment: MainAxisAlignment.center,
          ),
        ),
        bottomRule,
        const SizedBox(height: 1),
      ],
    );
    final Component framed;
    if (ascii == null) {
      framed = Container(
        decoration: BoxDecoration(
          color: theme.surface,
          border: BoxBorder.all(
            color: theme.primary,
            style: BoxBorderStyle.double,
          ),
          title: title == null
              ? null
              : BorderTitle(
                  text: ' $title ',
                  alignment: TitleAlignment.center,
                  style: TextStyle(
                    color: theme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: inner,
      );
    } else {
      // The modal frame's border is the arrangement's existing title
      // surface. Night Owl brands that surface without displacing the
      // user-supplied title; it never creates a new title surface.
      final frameTitle = nightOwl
          ? title == null
                ? _nightOwlBranding
                : '$_nightOwlBranding $title'
          : title;
      framed = ascii.shellFrame(
        emphasized: true,
        color: theme.primary,
        backgroundColor: theme.surface,
        padding: const EdgeInsets.symmetric(horizontal: 3),
        title: frameTitle,
        titleAlignment: TitleAlignment.center,
        titleStyle: TextStyle(
          color: theme.primary,
          fontWeight: FontWeight.bold,
        ),
        child: inner,
      );
    }
    return Padding(padding: const EdgeInsets.all(1), child: framed);
  }

  Component _inverseBands(
    TuiThemeData theme,
    bool boundedHeight,
    AsciiChrome? ascii,
    bool nightOwl,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: double.infinity,
          color: theme.primary,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: _titleBar(
            theme,
            surface: FormActionSurface.surface,
            onAccentBand: true,
            nightOwl: nightOwl,
          ),
        ),
        _bodyArea(boundedHeight),
        Container(
          width: double.infinity,
          color: theme.surface,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: _submitRegion(FormActionSurface.surface),
        ),
      ],
    );
  }

  Component _buildStructure(
    TuiThemeData theme,
    bool boundedHeight,
    AsciiChrome? ascii,
  ) {
    // Night Owl is the only shell treatment with an honest surface in a
    // single form: the existing title/header chrome. Treatments requiring
    // pagination, rotation, review, validation, or submission surfaces fall
    // back to ordinary skin-driven shell chrome.
    final nightOwl =
        ascii?.shellTreatmentOwns(AsciiShellSurface.shellTitleBranding) ??
        false;
    return switch (component.structureTheme) {
      SingleFormStructureTheme.minimal => _minimal(
        theme,
        boundedHeight,
        ascii,
        nightOwl,
      ),
      SingleFormStructureTheme.cardShell => _cardShell(
        theme,
        boundedHeight,
        ascii,
        nightOwl,
      ),
      SingleFormStructureTheme.modalFrame => _modalFrame(
        theme,
        boundedHeight,
        ascii,
        nightOwl,
      ),
      SingleFormStructureTheme.inverseBands => _inverseBands(
        theme,
        boundedHeight,
        ascii,
        nightOwl,
      ),
    };
  }

  @override
  Component build(BuildContext context) {
    return FormSubmitScope(
      submit: _submit,
      child: FormScope(
        controller: _controller,
        child: FormStructureScope(
          describe: () =>
              const FormStructureDescription(kind: FormStructureKind.single),
          navigateStructural: (_) => false,
          child: FormOverflowScope(
            coordinator: _overflowCoordinator,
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
                    final ascii = AsciiChrome.maybeOf(context);
                    final boundedHeight = constraints.maxHeight.isFinite;
                    final formWidth = component.width.resolve(
                      constraints.maxWidth,
                    );
                    return Align(
                      alignment: Alignment.topCenter,
                      child: SizedBox(
                        width: formWidth,
                        height: boundedHeight ? constraints.maxHeight : null,
                        child: _buildStructure(theme, boundedHeight, ascii),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
