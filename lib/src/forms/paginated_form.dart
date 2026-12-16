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
import '../pipeline/submission_feedback.dart';
import '../pipeline/submission_pipeline.dart';
import '../pipeline/validation.dart';
import '../presentation/form_review.dart';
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
///
/// ```dart
/// const FormPage(
///   title: 'Account',
///   layout: FormLayout(spacing: 1),
///   children: [
///     TextInput(label: 'account name'),
///   ],
/// );
/// ```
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
/// When the active field set is an overflowing body, the form clips it in
/// a scrollable body region with a persistent scrollbar and
/// focus-following scroll. Back, Next, and shell-provided Submit stay in
/// the shell's existing action region rather than entering the scrollable
/// body. Vertical scroll starts at the top whenever another field set
/// becomes active, before focus-following scroll reveals the active
/// participant.
///
/// ### Basic usage
///
/// ```dart
/// PaginatedForm(
///   onSuccess: (values) => 'Saved',
///   fieldSets: const [
///     FieldSet(
///       name: 'Account',
///       children: [TextInput(label: 'username')],
///     ),
///     FieldSet(
///       name: 'Contact',
///       children: [TextInput(label: 'email')],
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
///   onSuccess: (values) => 'Saved',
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
///   onSuccess: (values) => 'Saved',
///   fieldSets: const [
///     FieldSet(name: 'Basics', children: [TextInput(label: 'name')]),
///     FieldSet(name: 'Confirm', children: [ConfirmField(label: 'deploy')]),
///   ],
/// );
/// ```
///
/// ### Submission pipeline
///
/// ```dart
/// PaginatedForm(
///   validate: (values) => values['username'] == ''
///       ? const ValidationFailure([
///           ValidationIssue(label: 'username', message: 'Required'),
///         ])
///       : const ValidationSuccess(),
///   feedbackValidator: (values) => const ValidationSuccess(),
///   validatingMessage: 'Checking account...',
///   processingMessage: 'Creating account...',
///   onCancel: () => print('cancelled'),
///   onSuccess: (values) async => 'Created',
///   fieldSets: const [
///     FieldSet(name: 'Account', children: [TextInput(label: 'username')]),
///   ],
/// );
/// ```
///
/// ### Layout and modal navigation
///
/// ```dart
/// PaginatedForm(
///   layout: const FormLayout(spacing: 0),
///   navigationChord: const FormKeyChord(LogicalKey.keyN, ctrl: true),
///   vimNavigation: true,
///   onSuccess: (values) => null,
///   fieldSets: const [
///     FieldSet(name: 'Account', children: [TextInput(label: 'username')]),
///   ],
/// );
/// ```
///
/// ### Generated help
///
/// ```dart
/// PaginatedForm(
///   leadingHelpSections: const [
///     FormHelpSection(title: 'Wizard', lines: ['Next never validates.']),
///   ],
///   trailingHelpSections: const [
///     FormHelpSection(title: 'Support', lines: ['See the setup guide.']),
///   ],
///   fieldHelpHints: const {
///     'username': ['Lowercase letters and digits only'],
///   },
///   onSuccess: (values) => null,
///   fieldSets: const [
///     FieldSet(name: 'Account', children: [TextInput(label: 'username')]),
///   ],
/// );
/// ```
///
/// ### Compatibility pages list (`pages`)
///
/// Deprecated [pages] remains source-compatible with the original `FormPage`
/// API. New code should use [fieldSets]:
///
/// ```dart
/// PaginatedForm(
///   pages: const [
///     FormPage(title: 'Account', children: [TextInput(label: 'username')]),
///   ],
///   onSuccess: (values) => null,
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
///   onSuccess: (values) => 'Saved',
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
    required this.onSuccess,
    this.validate,
    this.feedbackValidator,
    this.onCancel,
    this.validatingMessage = defaultValidatingMessage,
    this.processingMessage = defaultProcessingMessage,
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
    this.review,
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

  /// Optional application-owned validation of the fixed submission, run
  /// only when Submit is activated on the final field set. Back and Next
  /// never validate.
  ///
  /// Returns a [ValidationResult] verdict. When omitted every submission is
  /// accepted. Exceptions are reported as operational failures without
  /// retryable work.
  final SubmissionValidator<Map<String, Object?>>? validate;

  /// Application-owned work invoked with the same fixed submission after
  /// validation succeeds. May be synchronous or asynchronous and may
  /// return an optional success message; blank messages produce no success
  /// chrome. Exceptions are operational failures offering Retry while the
  /// answers remain unchanged.
  final SubmissionSuccessHandler<Map<String, Object?>> onSuccess;

  /// Optional validator used only for reactive correction feedback after a
  /// submit-initiated validation failure. Falls back to [validate]. It never
  /// invokes [onSuccess].
  final SubmissionValidator<Map<String, Object?>>? feedbackValidator;

  /// Optional hook invoked when the user cancels pending validation or
  /// success work. Cancellation is offered only when provided; it logically
  /// abandons the pending generation rather than stopping arbitrary futures.
  final SubmissionCancelHandler? onCancel;

  /// Status text shown while [validate] is pending.
  final String validatingMessage;

  /// Status text shown while [onSuccess] is pending.
  final String processingMessage;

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

  /// The form-registered live review appended as the final field set.
  /// Reviews are never valid user-supplied field-set children.
  final FormReview? review;

  @override
  State<PaginatedForm> createState() => _PaginatedFormState();
}

class _PaginatedFormState extends State<PaginatedForm> {
  late final FormController _controller =
      component.controller ?? FormController();
  late final FormOverflowScrollCoordinator _overflowCoordinator =
      FormOverflowScrollCoordinator();
  late final SubmissionPipeline<Map<String, Object?>> _pipeline =
      SubmissionPipeline<Map<String, Object?>>(
        formController: _controller,
        capture: _controller.snapshot,
        readCurrent: (_) => _controller.snapshot(),
        onSuccess: component.onSuccess,
      );

  var _fieldSetIndex = 0;
  var _elementActive = true;
  late final List<String> _names;

  List<FieldSet> get _fieldSets => [
    ...component.fieldSets,
    if (component.review != null)
      FieldSet(
        name: 'Review',
        ownsSubmitAction: component.review!.submitLabel != null,
        children: [FormReviewRegistrationScope(child: component.review!)],
      ),
  ];

  FieldSet get _activeSet => _fieldSets[_fieldSetIndex];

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
    validateLiveFormReview(component.review, 'PaginatedForm');
    for (final fieldSet in component.fieldSets) {
      validateNoChildFormReview(fieldSet.children, 'PaginatedForm');
    }
    final fieldSets = _fieldSets;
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
    _configurePipeline(_pipeline);
  }

  @override
  void didUpdateComponent(covariant PaginatedForm oldComponent) {
    super.didUpdateComponent(oldComponent);
    validateLiveFormReview(component.review, 'PaginatedForm');
    for (final fieldSet in component.fieldSets) {
      validateNoChildFormReview(fieldSet.children, 'PaginatedForm');
    }
    _configurePipeline(_pipeline);
  }

  @override
  void dispose() {
    _pipeline.dispose();
    _controller.removeListener(_handleControllerChange);
    _overflowCoordinator.dispose();
    super.dispose();
  }

  void _configurePipeline(SubmissionPipeline<Map<String, Object?>> pipeline) {
    pipeline
      ..validate = component.validate
      ..feedbackValidator = component.feedbackValidator
      ..onSuccess = component.onSuccess
      ..onCancel = component.onCancel
      ..validatingMessage = component.validatingMessage
      ..processingMessage = component.processingMessage;
  }

  void _handleControllerChange() {
    final nextSet = _controller.activeFieldSetIndex.clamp(
      0,
      _fieldSets.length - 1,
    );
    if (nextSet != _fieldSetIndex && mounted && _elementActive) {
      _overflowCoordinator.resetScroll();
      setState(() => _fieldSetIndex = nextSet);
    }
  }

  bool get _isFirstPage => _fieldSetIndex == 0;
  bool get _isLastPage => _fieldSetIndex == _fieldSets.length - 1;

  String get _pageHeader =>
      'Step ${_fieldSetIndex + 1}/${_fieldSets.length}: '
      '${_names[_fieldSetIndex]}';

  /// The active shell treatment, or null in compatibility mode or when the
  /// profile carries no shell treatment.
  ///
  /// The treatment dispatch below is intentionally surface-specific rather
  /// than centralized: the header, progress rail, frame title, and summary
  /// readouts are distinct surfaces, and each treatment claims only the
  /// surfaces it honestly supports. A single shared dispatcher would have to
  /// invent one answer for all surfaces, which is exactly the overreach the
  /// selective model forbids. Exhaustive `switch` matching over the closed
  /// treatment catalog keeps every fallback visible at the surface where it
  /// occurs.
  AsciiShellTreatment? _treatment(AsciiChrome? chrome) {
    return chrome?.profile.shellTreatment;
  }

  /// The header readout for the active field set.
  ///
  /// In compatibility mode and for treatments without a navigation/header
  /// surface this is the ordinary `Step x/N: name` text. Selective shell
  /// treatments replace the readout on the same surface rather than
  /// inventing a new one. Field set names are user-supplied and are never
  /// rewritten; only Noctua-owned surrounding chrome changes.
  String _headerText(AsciiChrome? chrome) {
    return switch (_treatment(chrome)) {
      AsciiShellTreatment.breadcrumbWizard => _breadcrumbLine(chrome!),
      AsciiShellTreatment.missionControl => '${_names[_fieldSetIndex]} MODULE',
      AsciiShellTreatment.kanbanConsole => _kanbanLine(),
      AsciiShellTreatment.nightOwl => '(o o) $_pageHeader',
      _ => _pageHeader,
    };
  }

  /// The Breadcrumb Wizard readout: completed crumbs carry the skin's done
  /// marker, the current crumb is bracketed, and upcoming crumbs are plain.
  String _breadcrumbLine(AsciiChrome chrome) {
    final skin = chrome.skin;
    final parts = <String>[
      for (var i = 0; i < _names.length; i++)
        if (i < _fieldSetIndex)
          '${skin.stepDone} ${_names[i]}'
        else if (i == _fieldSetIndex)
          '${skin.actionPrefix}${_names[i]}${skin.actionSuffix}'
        else
          _names[i],
    ];
    return parts.join(' > ');
  }

  /// The Kanban Console stage readout. Paginated forms honestly own
  /// done/current/upcoming state, so TODO/DOING/DONE stages map onto the
  /// linear field set sequence without inventing retention semantics.
  String _kanbanLine() {
    String cards(Iterable<String> names) {
      return names.map((name) => '[ $name ]').join(' ');
    }

    String stage(String label, String stageCards) {
      return stageCards.isEmpty ? '$label:' : '$label: $stageCards';
    }

    final todo = cards(_names.skip(_fieldSetIndex + 1));
    final doing = cards(<String>[_names[_fieldSetIndex]]);
    final done = cards(_names.take(_fieldSetIndex));
    return '${stage('TODO', todo)} | '
        '${stage('DOING', doing)} | '
        '${stage('DONE', done)}';
  }

  /// The Milestone Line readout: skin step markers joined by short rules
  /// with the positional counter, replacing the Unicode stepper nodes.
  String _milestoneLine(AsciiChrome chrome) {
    final skin = chrome.skin;
    final connector = skin.horizontalDivider * 4;
    final nodes = <String>[
      for (var i = 0; i < _names.length; i++)
        i < _fieldSetIndex
            ? skin.stepDone
            : i == _fieldSetIndex
            ? skin.stepCurrent
            : skin.stepUpcoming,
    ];
    return '${nodes.join(connector)} ${_fieldSetIndex + 1}/${_names.length}';
  }

  /// The progress meter text for meter slots.
  ///
  /// Compatibility mode keeps the exact Unicode block meter. In ASCII mode
  /// the meter is skin-driven, with Milestone Line and Mission Control
  /// replacing the meter on the same surface because they own paginated
  /// progress or counter chrome.
  String _progressText(AsciiChrome? chrome) {
    if (chrome == null) {
      final filled = '█' * (_fieldSetIndex + 1);
      final empty = '░' * (_fieldSets.length - _fieldSetIndex - 1);
      return '$filled$empty ${_fieldSetIndex + 1}/${_fieldSets.length}';
    }
    switch (_treatment(chrome)) {
      case AsciiShellTreatment.milestoneLine:
        return _milestoneLine(chrome);
      case AsciiShellTreatment.missionControl:
        return 'T-${_fieldSetIndex + 1}/${_fieldSets.length}';
      default:
        final skin = chrome.skin;
        final filled = skin.progressFilled * (_fieldSetIndex + 1);
        final empty =
            skin.progressEmpty * (_fieldSets.length - _fieldSetIndex - 1);
        return '$filled$empty '
            '${_fieldSetIndex + 1}/${_fieldSets.length}';
    }
  }

  /// A horizontal shell divider. Compatibility mode keeps the exact
  /// Nocterm divider (including modal double rules); ASCII mode renders the
  /// skin's strict-ASCII rule instead.
  Component _shellDivider(
    AsciiChrome? chrome,
    Color color, {
    bool doubleRule = false,
  }) {
    return asciiShellDivider(chrome, color: color, doubleRule: doubleRule);
  }

  void _goToPage(int index) {
    _overflowCoordinator.resetScroll();
    setState(() {
      _fieldSetIndex = index.clamp(0, _fieldSets.length - 1);
    });
    _controller.setActiveFieldSet(_fieldSetIndex);
  }

  bool _navigateStructural(int delta) {
    final target = _fieldSetIndex + delta;
    if (target >= 0 && target < _fieldSets.length && target != _fieldSetIndex) {
      _goToPage(target);
    }
    return true;
  }

  void _submit() => _pipeline.submit();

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
            kind: FormStructureKind.paginated,
            fieldSetNames: List.unmodifiable(_names),
            activeFieldSetIndex: _fieldSetIndex,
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
                  builder: (context, constraints) {
                    final theme = TuiTheme.of(context);
                    final chrome = AsciiChrome.maybeOf(context);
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
                          chrome,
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
      ),
    );
  }

  Component _buildStructure(
    TuiThemeData theme,
    AsciiChrome? chrome, {
    required double width,
    required bool boundedHeight,
  }) {
    return switch (_activeSet.structureTheme as PaginatedFormStructureTheme? ??
        component.structureTheme) {
      PaginatedFormStructureTheme.cardShell => _cardShell(
        theme,
        chrome,
        boundedHeight,
      ),
      PaginatedFormStructureTheme.minimal => _minimal(
        theme,
        chrome,
        boundedHeight,
      ),
      PaginatedFormStructureTheme.summaryAside => _summaryAside(
        theme,
        chrome,
        width,
        boundedHeight,
      ),
      PaginatedFormStructureTheme.stepperHeader => _stepperHeader(
        theme,
        chrome,
        boundedHeight,
      ),
      PaginatedFormStructureTheme.modalFrame => _modalFrame(
        theme,
        chrome,
        boundedHeight,
      ),
      PaginatedFormStructureTheme.inverseBands => _inverseBands(
        theme,
        chrome,
        boundedHeight,
      ),
    };
  }

  /// Whether [chrome] selects a treatment whose paginated step presentation
  /// replaces the summary-aside step list. Step Rail carries the steps in
  /// its rail and Breadcrumb Wizard carries them in its readout, so the
  /// aside list would only repeat them.
  bool _asideStepsSuppressed(AsciiChrome chrome) {
    return switch (_treatment(chrome)) {
      AsciiShellTreatment.stepRail ||
      AsciiShellTreatment.breadcrumbWizard => true,
      _ => false,
    };
  }

  Component _cardShell(
    TuiThemeData theme,
    AsciiChrome? chrome,
    bool boundedHeight,
  ) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 1),
        _header(theme, chrome),
        const SizedBox(height: 1),
        _bodyArea(theme, chrome, boundedHeight),
        _shellDivider(chrome, theme.outlineVariant),
        _actionsRow(MainAxisAlignment.end),
        const SizedBox(height: 1),
      ],
    );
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
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: content,
            )
          : chrome.shellFrame(
              color: theme.outline,
              backgroundColor: theme.surface,
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: content,
            ),
    );
  }

  Component _minimal(
    TuiThemeData theme,
    AsciiChrome? chrome,
    bool boundedHeight,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 1),
          _header(theme, chrome),
          _shellDivider(chrome, theme.outline),
          _bodyArea(theme, chrome, boundedHeight),
          _shellDivider(chrome, theme.outline),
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
    AsciiChrome? chrome,
    double width,
    bool boundedHeight,
  ) {
    final body = _summaryBody(theme, chrome, width, boundedHeight);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, top: 1, bottom: 1),
          child: _header(theme, chrome),
        ),
        if (boundedHeight) Expanded(child: body) else body,
        _shellDivider(chrome, theme.outlineVariant),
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

  Component _summaryBody(
    TuiThemeData theme,
    AsciiChrome? chrome,
    double width,
    bool boundedHeight,
  ) {
    final asideWidth = width < 64 ? 18.0 : 24.0;
    final asideContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 1),
        Text(
          'PROGRESS',
          style: TextStyle(color: theme.secondary, fontWeight: FontWeight.bold),
        ),
        Text(_progressText(chrome), style: TextStyle(color: theme.secondary)),
        const SizedBox(height: 1),
        if (chrome == null || !_asideStepsSuppressed(chrome))
          ..._asideStepRows(theme, chrome),
        const SizedBox(height: 1),
      ],
    );
    return Row(
      crossAxisAlignment: boundedHeight
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 7,
          child: _pagesContent(boundedHeight, theme: theme, chrome: chrome),
        ),
        const SizedBox(width: 1),
        SizedBox(
          width: asideWidth,
          child: chrome == null
              ? Container(
                  decoration: BoxDecoration(
                    color: theme.surface,
                    border: BoxBorder.all(
                      color: theme.outlineVariant,
                      style: BoxBorderStyle.rounded,
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: asideContent,
                )
              : chrome.shellFrame(
                  color: theme.outlineVariant,
                  backgroundColor: theme.surface,
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: asideContent,
                ),
        ),
        const SizedBox(width: 1),
      ],
    );
  }

  /// The step-position content of the stepper header's node row.
  ///
  /// Compatibility mode keeps the rounded Unicode nodes and em-dash
  /// connector. In ASCII mode the nodes use strict-ASCII frames and
  /// connectors. Treatments that own paginated progress or navigation
  /// replace the node row on the same surface; Step Rail suppresses it
  /// because the rail already carries step position beside the body.
  List<Component> _stepperSlotChildren(
    TuiThemeData theme,
    AsciiChrome? chrome,
  ) {
    if (chrome == null) {
      return [
        for (var i = 0; i < _names.length; i++) ...[
          _stepperNode(theme, chrome, i, _names[i]),
          if (i < _names.length - 1)
            Text(' ─ ', style: TextStyle(color: theme.outline)),
        ],
      ];
    }
    switch (_treatment(chrome)) {
      case AsciiShellTreatment.stepRail:
        return const [];
      case AsciiShellTreatment.breadcrumbWizard:
        return [
          Text(
            _breadcrumbLine(chrome),
            style: TextStyle(color: theme.secondary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ];
      case AsciiShellTreatment.milestoneLine:
        return [
          Text(
            _milestoneLine(chrome),
            style: TextStyle(color: theme.secondary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ];
      case AsciiShellTreatment.kanbanConsole:
        return [
          Text(
            _kanbanLine(),
            style: TextStyle(color: theme.secondary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ];
      default:
        return [
          for (var i = 0; i < _names.length; i++) ...[
            _stepperNode(theme, chrome, i, _names[i]),
            if (i < _names.length - 1)
              Text(
                ' ${chrome.skin.horizontalDivider} ',
                style: TextStyle(color: theme.outline),
              ),
          ],
        ];
    }
  }

  Component _stepperHeader(
    TuiThemeData theme,
    AsciiChrome? chrome,
    bool boundedHeight,
  ) {
    return Column(
      children: [
        const SizedBox(height: 1),
        Row(
          children: [
            const Spacer(),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: _stepperSlotChildren(theme, chrome),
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
        _shellDivider(chrome, theme.outline),
        _bodyArea(theme, chrome, boundedHeight),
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
                        _progressText(chrome),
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
                    _progressText(chrome),
                    style: TextStyle(color: theme.secondary),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                  ),
                ),
        ),
      ],
    );
  }

  Component _modalFrame(
    TuiThemeData theme,
    AsciiChrome? chrome,
    bool boundedHeight,
  ) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 1),
        _header(theme, chrome),
        _shellDivider(chrome, theme.outlineVariant, doubleRule: true),
        _bodyArea(theme, chrome, boundedHeight),
        _shellDivider(chrome, theme.outlineVariant, doubleRule: true),
        _actionsRow(MainAxisAlignment.center),
        const SizedBox(height: 1),
      ],
    );
    final stepTitle = 'STEP ${_fieldSetIndex + 1}/${_fieldSets.length}';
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
                  text: ' $stepTitle ',
                  alignment: TitleAlignment.center,
                  style: TextStyle(
                    color: theme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: content,
            )
          : chrome.shellFrame(
              color: theme.primary,
              backgroundColor: theme.surface,
              padding: const EdgeInsets.symmetric(horizontal: 3),
              // Night Owl brands this existing frame-title surface only;
              // every other treatment keeps the honest positional title.
              title: _treatment(chrome) == AsciiShellTreatment.nightOwl
                  ? '(o o) NOCTUA'
                  : stepTitle,
              titleAlignment: TitleAlignment.center,
              titleStyle: TextStyle(
                color: theme.primary,
                fontWeight: FontWeight.bold,
              ),
              child: content,
            ),
    );
  }

  Component _inverseBands(
    TuiThemeData theme,
    AsciiChrome? chrome,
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
                child: Text(
                  _headerText(chrome),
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
        _bodyArea(theme, chrome, boundedHeight),
        Container(
          width: double.infinity,
          color: theme.surface,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: component.layout.actionAlignment == null
              ? Row(
                  children: [
                    _backAction(),
                    const Spacer(),
                    Text(
                      _progressText(chrome),
                      style: TextStyle(color: theme.outline),
                    ),
                    const Spacer(),
                    _primaryAction(),
                  ],
                )
              : _alignedActionsWithProgress(
                  component.layout.actionAlignment!,
                  Text(
                    _progressText(chrome),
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
    TuiThemeData theme,
    AsciiChrome? chrome,
    bool boundedHeight, {
    EdgeInsets padding = EdgeInsets.zero,
  }) {
    final content = _pagesContent(
      boundedHeight,
      padding: padding,
      theme: theme,
      chrome: chrome,
    );
    if (!boundedHeight) {
      return content;
    }
    return Expanded(child: content);
  }

  /// Paginated field set bodies use the shared overflowing-body arrangement.
  /// Fitting bodies retain their ordinary bounded-column layout, including
  /// direct flex behavior; an overflowing active body becomes a scrollable
  /// body region while inactive bodies remain mounted at zero size.
  ///
  /// When the Step Rail shell treatment is active the field-set column gains a
  /// vertical progress rail on its leading edge. The rail is visual chrome
  /// only: it does not register fields, capture keys, or change the
  /// overflowing-body arrangement of the body it sits beside.
  Component _pagesContent(
    bool boundedHeight, {
    EdgeInsets padding = EdgeInsets.zero,
    TuiThemeData? theme,
    AsciiChrome? chrome,
  }) {
    Component content = _pagesColumn(boundedHeight);
    if (chrome != null &&
        theme != null &&
        _treatment(chrome) == AsciiShellTreatment.stepRail) {
      content = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: _railWidth(chrome), child: _stepRail(theme, chrome)),
          const SizedBox(width: 1),
          Expanded(child: content),
        ],
      );
    }
    return Padding(padding: padding, child: content);
  }

  /// The width of the Step Rail column: wide enough for the longest
  /// marker-number-name row, capped so narrow forms keep most of their
  /// width for the body. Rows ellipsize rather than rewriting names.
  double _railWidth(AsciiChrome chrome) {
    final skin = chrome.skin;
    final markerWidth = [
      skin.stepDone.length,
      skin.stepCurrent.length,
      skin.stepUpcoming.length,
    ].reduce((a, b) => a > b ? a : b);
    final longestName = _names
        .map((name) => name.length)
        .fold(0, (a, b) => a > b ? a : b);
    final natural =
        markerWidth + 1 + '${_names.length}'.length + 1 + longestName;
    final capped = natural > 24 ? 24 : natural;
    return (capped < 8 ? 8 : capped).toDouble();
  }

  /// The Step Rail progress column: one row per field set with the skin's
  /// done/current/upcoming step markers and ambient-role state colors.
  Component _stepRail(TuiThemeData theme, AsciiChrome chrome) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < _names.length; i++) _railStep(theme, chrome, i),
      ],
    );
  }

  Component _railStep(TuiThemeData theme, AsciiChrome chrome, int index) {
    final active = index == _fieldSetIndex;
    final complete = index < _fieldSetIndex;
    final skin = chrome.skin;
    final marker = active
        ? skin.stepCurrent
        : complete
        ? skin.stepDone
        : skin.stepUpcoming;
    return Text(
      '$marker ${index + 1} ${_names[index]}',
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

  /// The vertical Kanban board rows used inside the summary aside when the
  /// Kanban Console treatment is active. Stage names are Noctua-owned
  /// chrome; card names are user-supplied field set names preserved exactly.
  List<Component> _kanbanAsideRows(TuiThemeData theme, AsciiChrome chrome) {
    List<Component> stageRows(
      String label,
      Iterable<String> cards,
      Color cardColor, {
      bool bold = false,
    }) {
      return [
        Text(
          '$label:',
          style: TextStyle(color: theme.secondary, fontWeight: FontWeight.bold),
          maxLines: 1,
        ),
        for (final card in cards)
          Text(
            '  [ $card ]',
            style: TextStyle(
              color: cardColor,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ];
    }

    return [
      ...stageRows('TODO', _names.skip(_fieldSetIndex + 1), theme.outline),
      ...stageRows(
        'DOING',
        <String>[_names[_fieldSetIndex]],
        theme.primary,
        bold: true,
      ),
      ...stageRows('DONE', _names.take(_fieldSetIndex), theme.success),
    ];
  }

  /// The per-step rows of the summary aside: Kanban Console replaces them
  /// with its vertical board; every other scoped presentation keeps the
  /// ordinary step rows with skin-driven or compatibility markers.
  List<Component> _asideStepRows(TuiThemeData theme, AsciiChrome? chrome) {
    if (chrome != null &&
        _treatment(chrome) == AsciiShellTreatment.kanbanConsole) {
      return _kanbanAsideRows(theme, chrome);
    }
    return [
      for (var i = 0; i < _names.length; i++)
        _summaryStep(theme, chrome, i, _names[i]),
    ];
  }

  Component _pagesColumn(bool boundedHeight) {
    final fieldSets = _fieldSets;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < fieldSets.length; i++)
          _fieldSet(i, fieldSets[i], boundedHeight: boundedHeight),
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: component.layout.padding.left,
          ),
          child: const SubmissionPipelineFeedback(),
        ),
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
    body = FormOverflowBody(
      coordinator: _overflowCoordinator,
      enabled: active,
      hasDirectVerticalFlex: formChildrenHaveDirectVerticalFlex(
        fieldSet.children,
      ),
      child: body,
    );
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

  Component _header(TuiThemeData theme, AsciiChrome? chrome) {
    return Row(
      children: [
        Expanded(
          child: Text(
            _headerText(chrome),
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

  Component _summaryStep(
    TuiThemeData theme,
    AsciiChrome? chrome,
    int index,
    String name,
  ) {
    final active = index == _fieldSetIndex;
    final complete = index < _fieldSetIndex;
    final skin = chrome?.skin;
    final marker = skin == null
        ? active
              ? '●'
              : complete
              ? '✓'
              : '○'
        : active
        ? skin.stepCurrent
        : complete
        ? skin.stepDone
        : skin.stepUpcoming;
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

  Component _stepperNode(
    TuiThemeData theme,
    AsciiChrome? chrome,
    int index,
    String name,
  ) {
    final active = index == _fieldSetIndex;
    final complete = index < _fieldSetIndex;
    final color = active
        ? theme.primary
        : complete
        ? theme.success
        : theme.outline;
    if (chrome != null) {
      return chrome.shellFrame(
        color: color,
        backgroundColor: active ? theme.primary : theme.surface,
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
