import 'package:nocterm/nocterm.dart';
// Nocterm does not export its terminal-cell width measurement publicly.
// ignore: implementation_imports
import 'package:nocterm/src/utils/unicode_width.dart';

import '../ascii/ascii_chrome.dart';
import '../ascii/ascii_theme_profile.dart';
import '../ascii/ascii_treatments.dart';
import '../core/form_action.dart';
import '../core/form_controller.dart';
import '../core/form_interaction.dart';
import '../core/form_help_hint.dart';
import '../core/form_layout.dart';
import '../core/form_overflow.dart';
import '../core/form_field.dart';
import '../core/form_scope.dart';
import '../pipeline/submission_feedback.dart';
import '../pipeline/submission_pipeline.dart';
import '../pipeline/validation.dart';
import '../presentation/form_review.dart';
import 'field_set.dart';

/// The horizontal extent of a [RotatingForm] within the available width.
typedef RotatingFormWidth = FormWidth;

/// The fixed arrangement of a [RotatingForm]'s name selector and active
/// body.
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

  /// Clickable names in a top accent band above the active body.
  inverseBands,
}

/// One named, independent form body inside a [RotatingForm].
///
/// Retained for source compatibility; use [FieldSet] directly. Rotating
/// forms additionally require at least one direct [StatefulFormField]
/// per set.
///
/// ```dart
/// RotatingFormEntry(
///   name: 'Triage',
///   theme: everforestLightMed,
///   submitLabel: 'Save triage',
///   structureTheme: RotatingFormStructureTheme.cardShell,
///   width: RotatingFormWidth.wide,
///   layout: const FormLayout(spacing: 1),
///   children: const [
///     TextInput(label: 'summary'),
///   ],
/// );
/// ```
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
///
/// ```dart
/// const RotatingFormSubmission(
///   formName: 'Incident intake',
///   formIndex: 0,
///   values: {'summary': 'Database unavailable'},
/// );
/// ```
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
///
/// ```dart
/// const RotatingFormChange(
///   previousIndex: 0,
///   activeIndex: 1,
///   activeName: 'Escalation',
/// );
/// ```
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
/// Rotation is internally owned: terminal users activate one of the
/// clickable, individually focusable name actions, or use modal structural
/// navigation. There is no imperative rotation API; consuming applications
/// may choose only [initialIndex].
///
/// ### Basic usage
///
/// ```dart
/// RotatingForm(
///   onSuccess: (submission) => 'Saved ${submission.formName}',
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
/// ### Per-set overrides
///
/// Each field set may override the rotating-level defaults. Switching
/// field sets can then rearrange and resize the whole navigation shell,
/// not merely replace the body:
///
/// ```dart
/// RotatingForm(
///   structureTheme: RotatingFormStructureTheme.minimal,
///   width: RotatingFormWidth.wide,
///   onSuccess: (submission) => null,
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
/// ### Submission pipeline
///
/// Validation receives the active set's [RotatingFormSubmission], not a map
/// of every rotating set:
///
/// ```dart
/// RotatingForm(
///   validate: (submission) => submission.values['email'] == ''
///       ? const ValidationFailure([
///           ValidationIssue(label: 'email', message: 'Required'),
///         ])
///       : const ValidationSuccess(),
///   feedbackValidator: (submission) => const ValidationSuccess(),
///   validatingMessage: 'Checking workflow...',
///   processingMessage: 'Saving workflow...',
///   onCancel: () => print('cancelled'),
///   onSuccess: (submission) async => 'Saved ${submission.formName}',
///   fieldSets: const [
///     FieldSet(name: 'Signup', children: [TextInput(label: 'email')]),
///   ],
/// );
/// ```
///
/// ### Rotation availability (`rotationEnabled`)
///
/// ```dart
/// RotatingForm(
///   rotationEnabled: false,
///   onSuccess: (submission) => null,
///   fieldSets: const [
///     FieldSet(name: 'Locked', children: [TextInput(label: 'email')]),
///   ],
/// );
/// ```
///
/// ### Layout and modal navigation
///
/// ```dart
/// RotatingForm(
///   layout: const FormLayout(spacing: 0),
///   navigationChord: const FormKeyChord(LogicalKey.keyN, ctrl: true),
///   vimNavigation: true,
///   onSuccess: (submission) => null,
///   fieldSets: const [
///     FieldSet(name: 'Signup', children: [TextInput(label: 'email')]),
///   ],
/// );
/// ```
///
/// ### Generated help
///
/// ```dart
/// RotatingForm(
///   leadingHelpSections: const [
///     FormHelpSection(title: 'Workflows', lines: ['Choose one workflow.']),
///   ],
///   trailingHelpSections: const [
///     FormHelpSection(title: 'Support', lines: ['See the runbook.']),
///   ],
///   fieldHelpHints: const {
///     'email': ['Use the incident contact address'],
///   },
///   onSuccess: (submission) => null,
///   fieldSets: const [
///     FieldSet(name: 'Signup', children: [TextInput(label: 'email')]),
///   ],
/// );
/// ```
///
/// ### Compatibility entries list (`entries`)
///
/// Deprecated [entries] remains source-compatible with the original
/// `RotatingFormEntry` API. New code should use [fieldSets]:
///
/// ```dart
/// RotatingForm(
///   entries: const [
///     RotatingFormEntry(
///       name: 'Signup',
///       children: [TextInput(label: 'email')],
///     ),
///   ],
///   onSuccess: (submission) => null,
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
    required this.onSuccess,
    this.validate,
    this.feedbackValidator,
    this.onCancel,
    this.validatingMessage = defaultValidatingMessage,
    this.processingMessage = defaultProcessingMessage,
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
    this.review,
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

  /// Optional application-owned validation of the fixed
  /// [RotatingFormSubmission] for the active field set. Configured once on
  /// the rotating form; field sets have no per-set overrides.
  ///
  /// Returns a [ValidationResult] verdict. When omitted every submission is
  /// accepted. Exceptions are reported as operational failures without
  /// retryable work.
  final SubmissionValidator<RotatingFormSubmission>? validate;

  /// Application-owned work invoked with the same fixed submission after
  /// validation succeeds. May be synchronous or asynchronous and may
  /// return an optional success message; blank messages produce no success
  /// chrome. Exceptions are operational failures offering Retry while the
  /// answers remain unchanged.
  final SubmissionSuccessHandler<RotatingFormSubmission> onSuccess;

  /// Optional validator used only for reactive correction feedback after a
  /// submit-initiated validation failure. Falls back to [validate]. It never
  /// invokes [onSuccess].
  final SubmissionValidator<RotatingFormSubmission>? feedbackValidator;

  /// Optional hook invoked when the user cancels pending validation or
  /// success work. Cancellation is offered only when provided; it logically
  /// abandons the pending generation rather than stopping arbitrary futures.
  final SubmissionCancelHandler? onCancel;

  /// Status text shown while [validate] is pending.
  final String validatingMessage;

  /// Status text shown while [onSuccess] is pending.
  final String processingMessage;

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

  /// Whether the name actions can commit a switch to another field set.
  ///
  /// When `false`, the names remain visible but cannot commit a switch via
  /// keyboard, mouse, or traversal activation. Rotation is additionally
  /// locked automatically while submission validation or success
  /// processing is pending.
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

  /// The form-registered live review placed after the active field set's
  /// user-supplied body. Reviews are never valid field-set children.
  final FormReview? review;

  @override
  State<RotatingForm> createState() => _RotatingFormState();
}

class _RotatingFormState extends State<RotatingForm> {
  late final FormController _controller =
      component.controller ?? FormController();
  late final FormOverflowScrollCoordinator _overflowCoordinator =
      FormOverflowScrollCoordinator();
  late final SubmissionPipeline<RotatingFormSubmission> _pipeline =
      SubmissionPipeline<RotatingFormSubmission>(
        formController: _controller,
        capture: _captureSubmission,
        readCurrent: _readCurrentSubmission,
        describeContext: (submission) => submission.formName,
        onSuccess: component.onSuccess,
      );
  var _pipelineBusy = false;

  late int _activeIndex;
  late final List<String> _names;
  var _focusFirstFieldPending = true;
  late int _lastRegistrationVersion;

  FieldSet get _activeSet => component.fieldSets[_activeIndex];

  @override
  void initState() {
    super.initState();
    _validateFieldSets();
    validateLiveFormReview(component.review, 'RotatingForm');
    for (final fieldSet in component.fieldSets) {
      validateNoChildFormReview(fieldSet.children, 'RotatingForm');
      validateUniqueFormFieldLabels(fieldSet.children);
    }
    _names = validateFieldSetNames(component.fieldSets, 'RotatingForm');
    _activeIndex = component.initialIndex;
    _controller.setActiveFieldSet(_activeIndex, _names[_activeIndex]);
    _lastRegistrationVersion = _controller.registrationVersion;
    _controller.addListener(_handleControllerChange);
    _configurePipeline(_pipeline);
    _pipeline.addListener(_handlePipelineChange);
  }

  @override
  void didUpdateComponent(covariant RotatingForm oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (!_sameFieldSets(oldComponent.fieldSets, component.fieldSets)) {
      throw StateError('RotatingForm field sets are fixed after mount');
    }
    validateLiveFormReview(component.review, 'RotatingForm');
    _configurePipeline(_pipeline);
  }

  @override
  void dispose() {
    _pipeline.removeListener(_handlePipelineChange);
    _pipeline.dispose();
    _controller.removeListener(_handleControllerChange);
    _overflowCoordinator.dispose();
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

  bool get _rotationEnabled => component.rotationEnabled && !_pipelineBusy;

  bool _ownsSubmitAction(FieldSet fieldSet) {
    return fieldSet.ownsSubmitAction ||
        component.review?.ownsSubmitAction == true;
  }

  void _handlePipelineChange() {
    final busy = _pipeline.isBusy;
    if (busy != _pipelineBusy && mounted) {
      setState(() => _pipelineBusy = busy);
    }
  }

  RotatingFormSubmission _captureSubmission() => RotatingFormSubmission(
    formName: _names[_activeIndex],
    formIndex: _activeIndex,
    values: _controller.snapshot(),
  );

  RotatingFormSubmission? _readCurrentSubmission(
    RotatingFormSubmission active,
  ) {
    if (active.formIndex != _activeIndex) {
      return null;
    }
    return _captureSubmission();
  }

  void _configurePipeline(SubmissionPipeline<RotatingFormSubmission> pipeline) {
    pipeline
      ..validate = component.validate
      ..feedbackValidator = component.feedbackValidator
      ..onSuccess = component.onSuccess
      ..onCancel = component.onCancel
      ..validatingMessage = component.validatingMessage
      ..processingMessage = component.processingMessage;
  }

  void _commitSwitch(int target) {
    if (!_rotationEnabled) {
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
    _pipeline.reset();
    _controller.setActiveFieldSet(target, _names[target]);
    _overflowCoordinator.resetScroll();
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
    if (_rotationEnabled) {
      _rotate(delta);
    }
    return true;
  }

  void _submit() => _pipeline.submit();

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
    return SubmissionPipelineScope(
      pipeline: _pipeline,
      child: _buildForm(context),
    );
  }

  Component _buildForm(BuildContext context) {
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

  /// The horizontal name selector. Every field-set name is an action,
  /// including a lone name whose activation is intentionally a no-op.
  Component _selector({
    required FormActionSurface surface,
    bool onAccentBand = false,
  }) {
    return _NameStrip(
      names: _names,
      activeIndex: _activeIndex,
      surface: surface,
      onAccentBand: onAccentBand,
      enabled: _rotationEnabled,
      onCommit: _commitSwitch,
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
      children: [
        ...fieldSet.children,
        if (component.review case final review?)
          FormReviewRegistrationScope(child: review),
      ],
      feedback: const SubmissionPipelineFeedback(),
      trailing: _ownsSubmitAction(fieldSet)
          ? null
          : _submitAction(fieldSet, layout),
    );
    final setTheme = fieldSet.theme;
    if (setTheme != null) {
      body = TuiTheme(data: setTheme, child: body);
    }
    return body;
  }

  /// The body area uses the shared overflowing-body arrangement. Fitting
  /// bodies retain the ordinary bounded-column layout; overflowing bodies
  /// are clipped by the internal scrollable body region.
  Component _bodyArea(FieldSet fieldSet, bool boundedHeight) {
    final layout = fieldSet.layout ?? component.layout;
    final content = FormOverflowBody(
      coordinator: _overflowCoordinator,
      pinnedTrailingExtent: _ownsSubmitAction(fieldSet)
          ? 0
          : shellSubmitActionRowHeight + layout.padding.bottom,
      hasDirectVerticalFlex: formChildrenHaveDirectVerticalFlex(
        fieldSet.children,
      ),
      child: _body(fieldSet),
    );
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
    Component outlineRule() => asciiShellDivider(chrome, color: theme.outline);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 1),
          _controlsRow(surface: FormActionSurface.canvas),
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
    final innerRule = asciiShellDivider(chrome, color: theme.outlineVariant);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 1),
        _controlsRow(surface: FormActionSurface.surface),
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
    Component innerRule() => asciiShellDivider(
      chrome,
      color: theme.outlineVariant,
      doubleRule: true,
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 1),
        _modalControls(),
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

  /// Top control row shared by [minimal] and [cardShell].
  Component _controlsRow({required FormActionSurface surface}) {
    return Row(
      children: [
        Expanded(child: _selector(surface: surface)),
        const SizedBox(width: 1),
        const FormHelpHint(),
      ],
    );
  }

  /// [modalFrame] controls: the selector on its own row.
  Component _modalControls() {
    return _controlsRow(surface: FormActionSurface.surface);
  }

  Component _inverseBands(
    TuiThemeData theme,
    FieldSet fieldSet,
    bool boundedHeight,
  ) {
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
/// Every name is an independent Tab stop and activation target. Enter,
/// Space, or a click commits that named form; activating the already-active
/// name is a no-op. Names scroll horizontally when they overflow the
/// available width.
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

  /// Called with the selected index when the user commits a name.
  final void Function(int index) onCommit;

  /// The surface the strip is rendered on, pairing normal name text with
  /// the matching `on*` foreground role.
  final FormActionSurface surface;

  /// Whether the strip sits on a primary-filled accent band.
  final bool onAccentBand;

  /// Whether the names can receive focus or commit a switch.
  final bool enabled;

  @override
  State<_NameStrip> createState() => _NameStripState();
}

class _NameStripState extends State<_NameStrip> {
  final _scrollController = ScrollController();

  /// The combined width of the active action delimiters, cached during
  /// build so scroll math outside the build phase stays correct.
  var _delimiterWidth = 2;

  @override
  void initState() {
    super.initState();
    _scheduleEnsureVisible(component.activeIndex);
  }

  @override
  void didUpdateComponent(covariant _NameStrip oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (oldComponent.activeIndex != component.activeIndex) {
      _scheduleEnsureVisible(component.activeIndex);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// The terminal-cell width of one name action: the user-supplied name,
  /// one space after each delimiter, and the delimiters themselves.
  double _itemExtent(int index) {
    return UnicodeWidth.stringWidth(component.names[index]) +
        2.0 +
        _delimiterWidth;
  }

  /// Scrolls a focused name into view after the current frame. Focus can
  /// change while the terminal is midway through a traversal notification,
  /// so scrolling is deliberately deferred rather than coupled to build.
  void _scheduleEnsureVisible(int index, {bool Function()? when}) {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted && (when?.call() ?? true)) {
        _ensureItemVisible(index);
      }
    });
  }

  /// Scrolls the strip just enough to keep the selected name visible.
  /// Item offsets are computed from the deterministic strip layout: each
  /// item renders as [_itemExtent] plus a one-cell separator.
  void _ensureItemVisible(int index) {
    var offset = 0.0;
    for (var i = 0; i < index; i++) {
      offset += _itemExtent(i) + 1;
    }
    _scrollController.ensureVisible(
      itemOffset: offset,
      itemExtent: _itemExtent(index),
    );
  }

  @override
  Component build(BuildContext context) {
    final skin = AsciiChrome.skinOf(context);
    _delimiterWidth = skin == null
        ? 2
        : skin.actionPrefix.length + skin.actionSuffix.length;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      controller: _scrollController,
      child: Row(
        children: [
          for (var i = 0; i < component.names.length; i++) ...[
            _NameAction(
              name: component.names[i],
              index: i,
              active: i == component.activeIndex,
              surface: component.surface,
              onAccentBand: component.onAccentBand,
              enabled: component.enabled,
              onCommit: component.onCommit,
              onFocused: (stillFocused) =>
                  _scheduleEnsureVisible(i, when: stillFocused),
            ),
            const SizedBox(width: 1),
          ],
        ],
      ),
    );
  }
}

/// One independently focusable form-name action in a [_NameStrip].
///
/// This is intentionally not a plain [FormAction]: the active form must
/// remain visually selected even while it is unfocused, while focus still
/// needs an independent underline treatment for keyboard traversal.
class _NameAction extends StatefulComponent {
  const _NameAction({
    required this.name,
    required this.index,
    required this.active,
    required this.onCommit,
    required this.onFocused,
    this.surface = FormActionSurface.canvas,
    this.onAccentBand = false,
    this.enabled = true,
  });

  /// The user-supplied field set name displayed inside action delimiters.
  final String name;

  /// This name's fixed index in selector order.
  final int index;

  /// Whether this name identifies the currently active field set.
  final bool active;

  /// Called with [index] when the user activates this name.
  final void Function(int index) onCommit;

  /// Called when controller focus moves to this action. The callback receives
  /// a live focus query so deferred scrolling cannot respond to stale focus.
  final void Function(bool Function() stillFocused) onFocused;

  /// The surface the action is rendered on.
  final FormActionSurface surface;

  /// Whether the action sits on a primary-filled accent band.
  final bool onAccentBand;

  /// Whether the action can receive focus or commit a switch.
  final bool enabled;

  @override
  State<_NameAction> createState() => _NameActionState();
}

class _NameActionState extends State<_NameAction> {
  FormController? _controller;
  int? _token;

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
        activate: _activate,
      );
      controller.addListener(_handleControllerChange);
    }
  }

  @override
  void dispose() {
    _unregister();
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

  bool? _renderedFocus;

  void _handleControllerChange() {
    if (!mounted || !_elementActive) {
      return;
    }
    final focused = _isFocused;
    if (focused != _renderedFocus) {
      _renderedFocus = focused;
      setState(() {});
    }
    if (focused) {
      component.onFocused(() => mounted && _elementActive && _isFocused);
    }
  }

  void _activate() {
    if (component.enabled) {
      component.onCommit(component.index);
    }
  }

  Color _normalColor(TuiThemeData theme) {
    if (component.onAccentBand) {
      return theme.onPrimary;
    }
    return _onSurfaceForeground(theme, component.surface);
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final focused = _isFocused;
    final Color foreground;
    final Color? background;
    final FontWeight weight;
    if (component.active) {
      foreground = component.onAccentBand ? theme.primary : theme.onPrimary;
      background = component.onAccentBand ? theme.onPrimary : theme.primary;
      weight = FontWeight.bold;
    } else if (focused) {
      foreground = component.onAccentBand ? theme.onPrimary : theme.primary;
      background = null;
      weight = FontWeight.bold;
    } else {
      foreground = _normalColor(theme);
      background = null;
      weight = FontWeight.normal;
    }
    return GestureDetector(
      onTap: component.enabled ? _activate : null,
      child: Focusable(
        focused: focused,
        onKeyEvent: (event) {
          if (event.logicalKey == LogicalKey.enter ||
              event.logicalKey == LogicalKey.space) {
            _activate();
            return true;
          }
          return false;
        },
        child: Text(
          AsciiChrome.actionLabel(context, component.name),
          style: TextStyle(
            color: foreground,
            backgroundColor: background,
            fontWeight: weight,
            decoration: focused ? TextDecoration.underline : null,
          ),
          maxLines: 1,
        ),
      ),
    );
  }
}
