import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;

import 'package:nocterm/nocterm.dart';

import '../ascii/ascii_chrome.dart';
import '../ascii/ascii_treatments.dart';
import '../core/form_action.dart';
import '../core/form_controller.dart';
import '../core/form_interaction.dart';
import '../core/form_overflow.dart';
import '../core/form_scope.dart';
import '../fields/color_fields.dart';
import '../fields/date_time_fields.dart';
import '../fields/file_fields.dart';
import '../pipeline/submission_feedback.dart';
import '../pipeline/submission_pipeline.dart';

/// The closed presentation form used by an ordinary [FormReview].
enum FormReviewPresentation {
  /// Canonical indented JSON object in submission-map order.
  json,

  /// Static aligned or compact key-and-value attrs rows.
  attrs,
}

/// The closed presentation form used by a [PaginatedFormReview].
enum PaginatedFormReviewPresentation {
  /// Canonical indented JSON object in submission-map order.
  json,

  /// Static aligned or compact key-and-value attrs rows.
  attrs,

  /// Interactive attrs rows grouped under field-set headings.
  editable,
}

/// Rejects direct review components in user-supplied form body children.
///
/// Reviews are form-registered through the form `review` property so the
/// container owns their placement. This function is internal infrastructure
/// shared by the form implementations and hidden from the public export.
void validateNoChildFormReview(List<Component> children, String owner) {
  if (children.any(
    (child) => child is FormReview || child is PaginatedFormReview,
  )) {
    throw ArgumentError.value(
      children,
      'children',
      '$owner does not accept reviews in children; pass the review as the '
          'form review property',
    );
  }
}

/// Rejects fixed snapshots registered through a form's live `review` property.
void validateLiveFormReview(FormReview? review, String owner) {
  if (review?.fixedValues != null) {
    throw ArgumentError.value(
      review,
      'review',
      '$owner review must be a live FormReview; render FormReview.fixed outside the form',
    );
  }
}

/// Marks the one form-owned placement where a live [FormReview] may appear.
///
/// This is internal infrastructure hidden from the public export. Because
/// forms wrap their entire subtree in [FormStructureScope], a review mounted
/// anywhere else inside a form can detect that it bypassed the `review` property
/// even when host layout components or custom wrappers hide it from shallow
/// child validation.
class FormReviewRegistrationScope extends InheritedComponent {
  const FormReviewRegistrationScope({super.key, required super.child});

  static bool isRegistered(BuildContext context) {
    return context
            .dependOnInheritedComponentOfExactType<
              FormReviewRegistrationScope
            >() !=
        null;
  }

  @override
  bool updateShouldNotify(FormReviewRegistrationScope oldComponent) => false;
}

/// Marks the one form-owned placement where a [PaginatedFormReview] may
/// appear.
class PaginatedFormReviewRegistrationScope extends InheritedComponent {
  const PaginatedFormReviewRegistrationScope({super.key, required super.child});

  static bool isRegistered(BuildContext context) {
    return context
            .dependOnInheritedComponentOfExactType<
              PaginatedFormReviewRegistrationScope
            >() !=
        null;
  }

  @override
  bool updateShouldNotify(PaginatedFormReviewRegistrationScope oldComponent) =>
      false;
}

const _compatibilityMaskedValue = '••••••••';
const _asciiMaskedValueLength = 8;
const _signatureBlank = '______________________';

/// A composable review of form answers.
///
/// The live default constructor reads the enclosing form's ordered field
/// views and therefore reflects exactly what a submission snapshot would
/// contain at that moment. Register it with the form's `review` property;
/// forms reject reviews supplied as body children so the container owns
/// review placement. `SingleForm` and `RotatingForm` render it after the
/// user-supplied active body. The `review` property accepts only live
/// reviews. [FormReview.fixed] reuses the same presentation for a submission
/// map captured earlier and may be rendered outside a form.
///
/// Ordinary reviews use [FormReviewPresentation.json] by default or
/// [FormReviewPresentation.attrs] for static key-and-value rows. Paginated
/// forms use the separate [PaginatedFormReview] type, which additionally
/// offers editable correction presentation.
///
/// ### Live review registered with a form
///
/// ```dart
/// SingleForm(
///   review: const FormReview(),
///   onSuccess: (values) => null,
///   children: const [],
/// )
/// ```
///
/// ### Static attrs presentation
///
/// ```dart
/// const FormReview(presentation: FormReviewPresentation.attrs)
/// ```
///
/// ### Review-owned submission (`submitLabel`, `showsSubmissionStatus`)
///
/// ```dart
/// const FormReview(
///   showsSubmissionStatus: true,
///   submitLabel: 'Publish release',
/// )
/// ```
///
/// ### Fixed review (`FormReview.fixed`)
///
/// ```dart
/// FormReview.fixed(
///   values: const {'name': 'Ada', 'enabled': true},
///   heading: 'Submitted answers',
///   presentation: FormReviewPresentation.attrs,
///   sensitiveLabels: {'access token'},
/// )
/// ```
class FormReview extends StatelessComponent {
  const FormReview({
    super.key,
    this.controller,
    this.heading = 'Review',
    String? maskedValue,
    this.contextLabel,
    this.sensitiveLabels = const {},
    this.presentation = FormReviewPresentation.json,
    this.submitLabel,
    this.showsSubmissionStatus = false,
  }) : _maskedValue = maskedValue, // ignore: prefer_initializing_formals
       fixedValues = null;

  /// Creates a review for values captured in an earlier submission.
  factory FormReview.fixed({
    Key? key,
    required Map<String, Object?> values,
    String? heading = 'Review',
    String? maskedValue,
    FormReviewPresentation presentation = FormReviewPresentation.json,
    String? contextLabel,
    Set<String> sensitiveLabels = const {},
  }) {
    return FormReview._(
      key: key,
      fixedValues: Map.unmodifiable(Map<String, Object?>.of(values)),
      heading: heading,
      maskedValue: maskedValue,
      presentation: presentation,
      contextLabel: contextLabel,
      sensitiveLabels: sensitiveLabels,
    );
  }

  const FormReview._({
    super.key,
    required this.fixedValues,
    required this.heading,
    required String? maskedValue,
    required this.presentation,
    required this.contextLabel,
    required this.sensitiveLabels,
  }) : _maskedValue = maskedValue, // ignore: prefer_initializing_formals
       controller = null,
       submitLabel = null,
       showsSubmissionStatus = false;

  /// An explicitly supplied controller. When null, the nearest [FormScope]
  /// is used for live reviews.
  final FormController? controller;

  /// Fixed submission values, or null for a live review.
  final Map<String, Object?>? fixedValues;

  /// Heading text. Null suppresses the heading.
  final String? heading;

  /// Display mask for sensitive nonempty answers.
  ///
  /// When the constructor parameter is omitted this remains the Unicode
  /// compatibility mask outside an ASCII scope. Inside an ASCII scope the
  /// active skin supplies the default mask instead. An explicitly supplied
  /// value is host-controlled presentation and is always used unchanged.
  String get maskedValue => _maskedValue ?? _compatibilityMaskedValue;

  final String? _maskedValue;

  /// The selected static presentation.
  final FormReviewPresentation presentation;

  /// Context text such as the active field set name.
  final String? contextLabel;

  /// Labels treated as sensitive when no live field metadata is available,
  /// or as an additional host override in fixed reviews.
  final Set<String> sensitiveLabels;

  /// When non-null, the review renders a [FormSubmitAction] with this
  /// label after its answer content, so the submit button lives inside the
  /// review body. The form automatically suppresses its shell-provided
  /// submit when this label is present.
  final String? submitLabel;

  /// Whether the review renders and therefore owns the submit action.
  bool get ownsSubmitAction => submitLabel != null;

  /// Whether this live review hosts the enclosing form's submission
  /// pipeline feedback.
  final bool showsSubmissionStatus;

  @override
  Component build(BuildContext context) {
    if (FormStructureScope.maybeOf(context) != null &&
        !FormReviewRegistrationScope.isRegistered(context)) {
      throw StateError(
        'FormReview cannot be a child of a form; pass it as the form review property',
      );
    }
    return _ReviewSurface(
      controller: controller,
      fixedValues: fixedValues,
      heading: heading,
      maskedValue: _maskedValue,
      contextLabel: contextLabel,
      sensitiveLabels: sensitiveLabels,
      presentation: switch (presentation) {
        FormReviewPresentation.json => _ReviewPresentation.json,
        FormReviewPresentation.attrs => _ReviewPresentation.attrs,
      },
      submitLabel: submitLabel,
      showsSubmissionStatus: showsSubmissionStatus,
      editLabel: 'Edit',
    );
  }
}

/// The live review type for a [PaginatedForm].
///
/// This type is deliberately separate from [FormReview]. It has no fixed
/// factory and is valid only as the `review` property of a paginated form,
/// where it becomes the generated final `Review` step. Its
/// [PaginatedFormReviewPresentation.editable] presentation groups attrs rows
/// under field-set headings and makes every row a focusable correction item.
///
/// ```dart
/// PaginatedForm(
///   review: const PaginatedFormReview(
///     presentation: PaginatedFormReviewPresentation.editable,
///     submitLabel: 'Publish release',
///   ),
///   onSuccess: (values) => null,
///   fieldSets: const [],
/// )
/// ```
class PaginatedFormReview extends StatelessComponent {
  const PaginatedFormReview({
    super.key,
    this.controller,
    this.heading = 'Review',
    String? maskedValue,
    this.contextLabel,
    this.sensitiveLabels = const {},
    this.presentation = PaginatedFormReviewPresentation.json,
    this.editLabel = 'Edit',
    this.submitLabel,
    this.showsSubmissionStatus = false,
  }) : _maskedValue = maskedValue; // ignore: prefer_initializing_formals

  /// An explicitly supplied controller. When null, the enclosing paginated
  /// form's controller is used.
  final FormController? controller;

  /// Heading text. Null suppresses the heading.
  final String? heading;

  /// Display mask for sensitive nonempty answers.
  String get maskedValue => _maskedValue ?? _compatibilityMaskedValue;

  final String? _maskedValue;

  /// The selected paginated presentation.
  final PaginatedFormReviewPresentation presentation;

  /// Context text appended to the heading when present.
  final String? contextLabel;

  /// Additional labels treated as sensitive.
  final Set<String> sensitiveLabels;

  /// The visible label of each field-set group's Edit action in editable
  /// presentation.
  final String editLabel;

  /// When non-null, the review renders a [FormSubmitAction] with this label
  /// after its answer content and suppresses the shell-provided submit.
  final String? submitLabel;

  /// Whether the review renders and therefore owns the submit action.
  bool get ownsSubmitAction => submitLabel != null;

  /// Whether this live review hosts the enclosing form's submission
  /// pipeline feedback.
  final bool showsSubmissionStatus;

  @override
  Component build(BuildContext context) {
    final structure = FormStructureScope.maybeOf(context);
    final registered = PaginatedFormReviewRegistrationScope.isRegistered(
      context,
    );
    if (structure != null && !registered) {
      throw StateError(
        'PaginatedFormReview cannot be a child of a form; pass it as the PaginatedForm review property',
      );
    }
    if (!registered ||
        structure == null ||
        structure.describe().kind != FormStructureKind.paginated) {
      throw StateError(
        'PaginatedFormReview can only be used as the PaginatedForm review property',
      );
    }
    return _ReviewSurface(
      controller: controller,
      fixedValues: null,
      heading: heading,
      maskedValue: _maskedValue,
      contextLabel: contextLabel,
      sensitiveLabels: sensitiveLabels,
      presentation: switch (presentation) {
        PaginatedFormReviewPresentation.json => _ReviewPresentation.json,
        PaginatedFormReviewPresentation.attrs => _ReviewPresentation.attrs,
        PaginatedFormReviewPresentation.editable =>
          _ReviewPresentation.editable,
      },
      submitLabel: submitLabel,
      showsSubmissionStatus: showsSubmissionStatus,
      editLabel: editLabel,
    );
  }
}

enum _ReviewPresentation { json, attrs, editable }

final class _ReviewEntry {
  const _ReviewEntry({
    required this.label,
    required this.value,
    required this.sensitive,
    this.fieldSetIndex,
  });

  final String label;
  final Object? value;
  final bool sensitive;
  final int? fieldSetIndex;
}

final class _AttrsRowData {
  const _AttrsRowData({
    required this.entry,
    required this.key,
    required this.value,
    required this.keyColumnWidth,
  });

  final _ReviewEntry entry;
  final String key;
  final String value;
  final int keyColumnWidth;
}

class _ReviewSurface extends StatefulComponent {
  const _ReviewSurface({
    required this.controller,
    required this.fixedValues,
    required this.heading,
    required this.maskedValue,
    required this.contextLabel,
    required this.sensitiveLabels,
    required this.presentation,
    required this.submitLabel,
    required this.showsSubmissionStatus,
    required this.editLabel,
  });

  final FormController? controller;
  final Map<String, Object?>? fixedValues;
  final String? heading;
  final String? maskedValue;
  final String? contextLabel;
  final Set<String> sensitiveLabels;
  final _ReviewPresentation presentation;
  final String? submitLabel;
  final bool showsSubmissionStatus;
  final String editLabel;

  @override
  State<_ReviewSurface> createState() => _ReviewSurfaceState();
}

class _ReviewSurfaceState extends State<_ReviewSurface> {
  FormController? _controller;
  var _elementActive = true;
  SubmissionPipelineView? _pipeline;
  Object? _submissionSurface;
  final _editableCoordinator = _EditableReviewCoordinator();

  bool get _hostsSubmissionStatus =>
      component.showsSubmissionStatus && component.fixedValues == null;

  @override
  void activate() {
    super.activate();
    _elementActive = true;
    _registerSubmissionSurface();
  }

  @override
  void deactivate() {
    _elementActive = false;
    _unregisterSubmissionSurface();
    super.deactivate();
  }

  void _registerSubmissionSurface() {
    final pipeline = _pipeline;
    if (!_hostsSubmissionStatus ||
        pipeline == null ||
        _submissionSurface != null) {
      return;
    }
    try {
      _submissionSurface = pipeline.registerReviewSurface();
    } on StateError catch (error, stack) {
      NoctermError.reportError(
        NoctermErrorDetails(
          exception: error,
          stack: stack,
          library: 'noctua',
          context: 'while registering review showsSubmissionStatus',
        ),
      );
    }
  }

  void _unregisterSubmissionSurface() {
    final token = _submissionSurface;
    if (token != null) {
      _pipeline?.unregisterReviewSurface(token);
      _submissionSurface = null;
    }
  }

  void _syncSubmissionSurface() {
    final pipeline = _hostsSubmissionStatus
        ? SubmissionPipelineScope.maybeOf(context)
        : null;
    if (!identical(pipeline, _pipeline) || pipeline == null) {
      _unregisterSubmissionSurface();
      _pipeline = pipeline;
    }
    _registerSubmissionSurface();
  }

  void _syncController() {
    if (component.fixedValues != null) {
      _detachController();
      return;
    }
    final controller = component.controller ?? FormScope.maybeOf(context);
    if (identical(controller, _controller)) {
      return;
    }
    _detachController();
    _controller = controller;
    controller?.addListener(_handleChanged);
  }

  void _detachController() {
    _controller?.removeListener(_handleChanged);
    _controller = null;
  }

  @override
  void didUpdateComponent(covariant _ReviewSurface oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (oldComponent.showsSubmissionStatus != component.showsSubmissionStatus) {
      _syncSubmissionSurface();
    }
    if (!identical(oldComponent.controller, component.controller) ||
        !identical(oldComponent.fixedValues, component.fixedValues)) {
      _syncController();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncSubmissionSurface();
    _syncController();
  }

  @override
  void dispose() {
    _unregisterSubmissionSurface();
    _detachController();
    super.dispose();
  }

  void _handleChanged() {
    if (!mounted || !_elementActive) {
      return;
    }
    final scheduler = SchedulerBinding.instance;
    if (scheduler.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      scheduler.addPostFrameCallback((_) {
        if (mounted && _elementActive) {
          setState(() {});
        }
      });
      return;
    }
    setState(() {});
  }

  String _maskedDisplayValue(BuildContext context) {
    final configuredMask = component.maskedValue;
    if (configuredMask != null) {
      return configuredMask;
    }
    final skin = AsciiChrome.skinOf(context);
    if (skin != null) {
      return skin.passwordMask * _asciiMaskedValueLength;
    }
    return _compatibilityMaskedValue;
  }

  List<_ReviewEntry> _entries() {
    final fixed = component.fixedValues;
    if (fixed != null) {
      return [
        for (final entry in fixed.entries)
          _ReviewEntry(
            label: entry.key,
            value: entry.value,
            sensitive: component.sensitiveLabels.contains(entry.key),
          ),
      ];
    }
    final controller = _controller;
    if (controller == null) {
      return const [];
    }
    return [
      for (final view in controller.fieldViews)
        _ReviewEntry(
          label: view.label,
          value: view.value,
          sensitive:
              view.isSensitive ||
              component.sensitiveLabels.contains(view.label),
          fieldSetIndex: view.fieldSetIndex,
        ),
    ];
  }

  AsciiChrome? _reviewSpineChrome(BuildContext context) {
    final chrome = AsciiChrome.maybeOf(context);
    if (chrome == null ||
        chrome.profile.shellTreatment != AsciiShellTreatment.reviewSpine ||
        component.presentation == _ReviewPresentation.json) {
      return null;
    }
    return chrome;
  }

  Component _signatureLine(BuildContext context) {
    final theme = TuiTheme.of(context);
    final signature = Text(
      'SIGNATURE: $_signatureBlank',
      style: TextStyle(color: theme.onSurface),
      softWrap: false,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    if (component.submitLabel case final label?) {
      return Row(
        children: [
          Expanded(child: signature),
          const SizedBox(width: 4),
          FormSubmitAction(label: label),
        ],
      );
    }
    return signature;
  }

  Component? get _submissionFeedback => _hostsSubmissionStatus
      ? const SubmissionPipelineFeedback(
          placement: SubmissionFeedbackPlacement.review,
        )
      : null;

  Component _reviewSpineDocument(
    BuildContext context,
    AsciiChrome chrome, {
    required String? headingText,
    required Component content,
  }) {
    final theme = TuiTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        chrome.shellFrame(
          title: headingText,
          titleStyle: TextStyle(
            color: theme.primary,
            fontWeight: FontWeight.bold,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 1),
          expandWidth: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [content],
          ),
        ),
        ?_submissionFeedback,
        _signatureLine(context),
      ],
    );
  }

  List<Component> _editableGroups(
    BuildContext context,
    List<_AttrsRowData> rows,
    FormController? controller,
    AsciiChrome? reviewSpine,
  ) {
    final theme = TuiTheme.of(context);
    final names =
        FormStructureScope.maybeOf(context)?.describe().fieldSetNames ??
        const <String>[];
    final byIndex = <int?, List<_AttrsRowData>>{};
    for (final row in rows) {
      byIndex.putIfAbsent(row.entry.fieldSetIndex, () => []).add(row);
    }
    final groups = <Component>[];
    for (final entry in byIndex.entries) {
      final fieldSetIndex = entry.key;
      final rows = entry.value;
      final name = fieldSetIndex != null && fieldSetIndex < names.length
          ? names[fieldSetIndex]
          : null;
      final header =
          name ??
          (fieldSetIndex != null ? 'Field set ${fieldSetIndex + 1}' : null);
      final children = <Component>[];
      if (header != null) {
        if (reviewSpine != null) {
          children.add(
            reviewSpine.horizontalRule(label: header, color: theme.secondary),
          );
        } else {
          children.add(
            Text(
              header,
              style: TextStyle(
                color: theme.secondary,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        }
      }
      for (final row in rows) {
        children.add(
          _EditableReviewRow(
            key: ValueKey('review-row-${row.entry.label}'),
            row: row,
            coordinator: _editableCoordinator,
          ),
        );
      }
      if (fieldSetIndex != null) {
        children.add(
          FormAction(
            label: component.editLabel,
            surface: FormActionSurface.canvas,
            onActivated: () =>
                controller?.setActiveFieldSet(fieldSetIndex, name),
          ),
        );
      }
      groups.add(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      );
    }
    return groups;
  }

  Component _answerContent(
    BuildContext context,
    List<_ReviewEntry> entries,
    String mask,
    FormController? controller,
    AsciiChrome? reviewSpine,
  ) {
    final rows = _buildAttrsRows(entries, mask);
    if (component.presentation == _ReviewPresentation.editable) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: _editableGroups(context, rows, controller, reviewSpine),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [for (final row in rows) _StaticAttrsRow(row: row)],
    );
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final entries = _entries();
    final fixed = component.fixedValues;
    final liveController = fixed == null ? _controller : null;
    final contextLabel =
        component.contextLabel ?? liveController?.activeFieldSetName;
    final heading = component.heading;
    final headingText = heading == null
        ? null
        : contextLabel == null
        ? heading
        : '$heading ($contextLabel)';
    final mask = _maskedDisplayValue(context);
    final reviewSpine = _reviewSpineChrome(context);

    if (component.presentation == _ReviewPresentation.json) {
      final json = _encodeReviewJson(entries, mask);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (headingText != null)
            Text(
              headingText,
              style: TextStyle(
                color: theme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          Text(json, style: TextStyle(color: theme.onSurface)),
          ?_submissionFeedback,
          if (component.submitLabel case final label?)
            FormSubmitAction(label: label),
        ],
      );
    }

    if (reviewSpine != null) {
      return _reviewSpineDocument(
        context,
        reviewSpine,
        headingText: headingText,
        content: _answerContent(
          context,
          entries,
          mask,
          liveController,
          reviewSpine,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (headingText != null)
          Text(
            headingText,
            style: TextStyle(color: theme.primary, fontWeight: FontWeight.bold),
          ),
        _answerContent(context, entries, mask, liveController, null),
        ?_submissionFeedback,
        if (component.submitLabel case final label?)
          FormSubmitAction(label: label),
      ],
    );
  }
}

abstract interface class _EditableRowHandle {
  bool get isFocused;
  void focus();
}

final class _EditableReviewCoordinator {
  final _rows = <_EditableRowHandle>[];

  void register(_EditableRowHandle row) {
    if (!_rows.contains(row)) {
      _rows.add(row);
    }
  }

  void unregister(_EditableRowHandle row) {
    _rows.remove(row);
  }

  void move(int delta) {
    if (_rows.isEmpty) {
      return;
    }
    var index = _rows.indexWhere((row) => row.isFocused);
    if (index < 0) {
      index = delta > 0 ? _rows.length - 1 : 0;
    }
    final next = (index + delta) % _rows.length;
    _rows[next < 0 ? next + _rows.length : next].focus();
  }
}

class _StaticAttrsRow extends StatelessComponent {
  const _StaticAttrsRow({required this.row});

  final _AttrsRowData row;

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth.floor()
            : null;
        return Text(
          _layoutAttrsLines(row, width).join('\n'),
          style: TextStyle(color: theme.onSurface),
          softWrap: false,
        );
      },
    );
  }
}

class _EditableReviewRow extends StatefulComponent {
  const _EditableReviewRow({
    super.key,
    required this.row,
    required this.coordinator,
  });

  final _AttrsRowData row;
  final _EditableReviewCoordinator coordinator;

  @override
  State<_EditableReviewRow> createState() => _EditableReviewRowState();
}

class _EditableReviewRowState extends State<_EditableReviewRow>
    implements _EditableRowHandle {
  FormController? _controller;
  int? _token;
  int? _fieldSetIndex;
  final _overflowRegistration = FormOverflowParticipantRegistration();
  var _elementActive = true;
  var _coordinatorRegistered = false;
  bool? _renderedFocus;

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

  bool get _focused {
    final controller = _controller;
    final token = _token;
    if (controller == null || token == null) {
      return false;
    }
    return controller.isFocused(token);
  }

  @override
  bool get isFocused => _focused;

  @override
  void focus() {
    final controller = _controller;
    final token = _token;
    if (controller != null && token != null) {
      controller.focusParticipant(token);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = FormScope.maybeOf(context);
    final fieldSetIndex = FieldSetScope.maybeOf(context)?.index;
    if (controller == _controller && fieldSetIndex == _fieldSetIndex) {
      return;
    }
    _unregister();
    _controller = controller;
    _fieldSetIndex = fieldSetIndex;
    if (controller != null) {
      _token = controller.registerAction(
        fieldSetIndex: fieldSetIndex,
        activate: () => controller.revealField(component.row.entry.label),
      );
      controller.addListener(_handleControllerChange);
    }
    _syncOverflowRegistration();
    _registerCoordinator();
  }

  @override
  void didUpdateComponent(covariant _EditableReviewRow oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (!identical(oldComponent.coordinator, component.coordinator)) {
      oldComponent.coordinator.unregister(this);
      _coordinatorRegistered = false;
      _registerCoordinator();
    }
  }

  void _registerCoordinator() {
    if (!_coordinatorRegistered) {
      component.coordinator.register(this);
      _coordinatorRegistered = true;
    }
  }

  @override
  void dispose() {
    component.coordinator.unregister(this);
    _coordinatorRegistered = false;
    _unregister();
    super.dispose();
  }

  void _unregister() {
    _overflowRegistration.unregister();
    final controller = _controller;
    final token = _token;
    if (controller != null && token != null) {
      controller.removeListener(_handleControllerChange);
      controller.unregister(token);
    }
    _controller = null;
    _token = null;
  }

  void _syncOverflowRegistration() {
    _overflowRegistration.sync(
      context: context,
      token: _token,
      elementActive: () => _elementActive,
      focused: () => _focused,
    );
  }

  void _handleControllerChange() {
    if (mounted && _elementActive) {
      final focused = _focused;
      if (focused != _renderedFocus) {
        _renderedFocus = focused;
        setState(() {});
      }
      final token = _token;
      if (token != null && focused) {
        _overflowRegistration.reveal();
      }
    }
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final focused = _focused;
    return Focusable(
      focused: focused,
      onKeyEvent: (event) {
        if (event.logicalKey == LogicalKey.arrowUp) {
          component.coordinator.move(-1);
          return true;
        }
        if (event.logicalKey == LogicalKey.arrowDown) {
          component.coordinator.move(1);
          return true;
        }
        if (event.logicalKey == LogicalKey.enter ||
            event.logicalKey == LogicalKey.space) {
          _controller?.revealField(component.row.entry.label);
          return true;
        }
        return false;
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth.isFinite
              ? constraints.maxWidth.floor()
              : null;
          return Text(
            _layoutAttrsLines(component.row, width).join('\n'),
            style: TextStyle(
              color: focused ? theme.primary : theme.onSurface,
              fontWeight: focused ? FontWeight.bold : FontWeight.normal,
            ),
            softWrap: false,
          );
        },
      ),
    );
  }
}

String _encodeReviewJson(List<_ReviewEntry> entries, String mask) {
  final map = <String, Object?>{};
  final active = HashSet<Object>.identity();
  for (final entry in entries) {
    final value = entry.sensitive && _shouldMaskSensitive(entry.value)
        ? mask
        : entry.value;
    map[entry.label] = _toJsonValue(value, active);
  }
  return const JsonEncoder.withIndent('  ').convert(map);
}

Object? _toJsonValue(Object? value, HashSet<Object> active) {
  if (value == null || value is bool) {
    return value;
  }
  if (value is num) {
    if (value is double && !value.isFinite) {
      throw FormatException(
        'Cannot encode non-finite number in review: $value',
      );
    }
    return value;
  }
  if (value is String) {
    return value;
  }
  final scalar = _canonicalScalarText(value);
  if (scalar != null) {
    return scalar;
  }
  if (value is Map) {
    _enterContainer(value, active);
    try {
      final result = <String, Object?>{};
      for (final entry in value.entries) {
        final key = entry.key;
        if (key is! String) {
          throw FormatException(
            'Cannot encode review map with non-string key: $key',
          );
        }
        result[key] = _toJsonValue(entry.value, active);
      }
      return result;
    } finally {
      active.remove(value);
    }
  }
  if (value is Iterable) {
    _enterContainer(value, active);
    try {
      return [for (final item in value) _toJsonValue(item, active)];
    } finally {
      active.remove(value);
    }
  }
  return value.toString();
}

void _enterContainer(Object container, HashSet<Object> active) {
  if (!active.add(container)) {
    throw FormatException('Cannot encode circular review value');
  }
}

bool _shouldMaskSensitive(Object? value) {
  if (value == null || value == '') {
    return false;
  }
  if (value is Iterable && value.isEmpty) {
    return false;
  }
  if (value is Map && value.isEmpty) {
    return false;
  }
  return true;
}

List<_AttrsRowData> _buildAttrsRows(List<_ReviewEntry> entries, String mask) {
  final renderedKeys = [
    for (final entry in entries) _quoteAttrsScalar(entry.label),
  ];
  var keyColumnWidth = 0;
  for (final key in renderedKeys) {
    if (key.length > keyColumnWidth) {
      keyColumnWidth = key.length;
    }
  }
  return [
    for (var i = 0; i < entries.length; i++)
      _AttrsRowData(
        entry: entries[i],
        key: renderedKeys[i],
        value: entries[i].sensitive && _shouldMaskSensitive(entries[i].value)
            ? mask
            : _renderAttrsValue(entries[i].value, HashSet<Object>.identity()),
        keyColumnWidth: keyColumnWidth,
      ),
  ];
}

List<String> _layoutAttrsLines(_AttrsRowData row, int? width) {
  final compact =
      width != null &&
      (row.keyColumnWidth * 2 > width || width - (row.keyColumnWidth + 3) < 1);
  return compact
      ? _compactAttrsLines(row.key, row.value, width)
      : _wideAttrsLines(row.key, row.value, row.keyColumnWidth, width);
}

List<String> _wideAttrsLines(
  String key,
  String value,
  int keyColumnWidth,
  int? width,
) {
  final firstPrefix = '${key.padRight(keyColumnWidth)} = ';
  final continuationPrefix = ' ' * (keyColumnWidth + 3);
  if (width == null) {
    return ['$firstPrefix$value'];
  }
  final valueWidth = math.max(1, width - (keyColumnWidth + 3));
  final chunks = _wrapText(value, valueWidth);
  return [
    '$firstPrefix${chunks.first}',
    for (final chunk in chunks.skip(1)) '$continuationPrefix$chunk',
  ];
}

List<String> _compactAttrsLines(String key, String value, int? width) {
  if (width == null) {
    return ['$key=$value'];
  }
  final keyLimit = math.max(1, width - 2);
  final keyChunks = key.length <= keyLimit ? [key] : _wrapText(key, keyLimit);
  final lastKey = keyChunks.last;
  final valueStart = lastKey.length + 1;
  final valueWidth = math.max(1, width - valueStart);
  final chunks = _wrapText(value, valueWidth);
  return [
    for (final chunk in keyChunks.take(keyChunks.length - 1)) chunk,
    '$lastKey=${chunks.first}',
    for (final chunk in chunks.skip(1)) '${' ' * valueStart}$chunk',
  ];
}

List<String> _wrapText(String text, int width) {
  if (width <= 0) {
    return [text];
  }
  if (text.isEmpty) {
    return [''];
  }
  final runes = text.runes.toList();
  final chunks = <String>[];
  for (var i = 0; i < runes.length; i += width) {
    final end = math.min(i + width, runes.length);
    chunks.add(String.fromCharCodes(runes.sublist(i, end)));
  }
  return chunks;
}

String _renderAttrsValue(Object? value, HashSet<Object> active) {
  if (value == null) {
    return 'null';
  }
  if (value is bool) {
    return value ? 'true' : 'false';
  }
  if (value is num) {
    if (value is double && !value.isFinite) {
      throw FormatException(
        'Cannot render non-finite number in review: $value',
      );
    }
    return value.toString();
  }
  if (value is String) {
    return _quoteAttrsScalar(value);
  }
  final scalar = _canonicalScalarText(value);
  if (scalar != null) {
    return _quoteAttrsScalar(scalar);
  }
  if (value is Map) {
    _enterContainer(value, active);
    try {
      final rendered = <({String key, String value})>[];
      for (final entry in value.entries) {
        rendered.add((
          key: _renderAttrsValue(entry.key, active),
          value: _renderAttrsValue(entry.value, active),
        ));
      }
      rendered.sort((a, b) {
        final byKey = a.key.compareTo(b.key);
        return byKey != 0 ? byKey : a.value.compareTo(b.value);
      });
      return 'map[${rendered.map((entry) => '${entry.key}:${entry.value}').join(' ')}]';
    } finally {
      active.remove(value);
    }
  }
  if (value is Iterable) {
    _enterContainer(value, active);
    try {
      final items = [for (final item in value) _renderAttrsValue(item, active)];
      return '[${items.join(' ')}]';
    } finally {
      active.remove(value);
    }
  }
  return _quoteAttrsScalar(value.toString());
}

String? _canonicalScalarText(Object value) {
  if (value is DateTime) {
    return value.toIso8601String();
  }
  if (value is Date ||
      value is Time ||
      value is Month ||
      value is Week ||
      value is LocalDateTime) {
    return value.toString();
  }
  if (value is RgbColor) {
    return value.toHex();
  }
  if (value is FilePathValue) {
    return value.path;
  }
  return null;
}

bool _needsAttrsQuoting(String text) {
  if (text.isEmpty) {
    return true;
  }
  for (final rune in text.runes) {
    if (rune == 0x22 ||
        rune == 0x3D ||
        _isUnicodeWhitespace(rune) ||
        _isNonPrinting(rune)) {
      return true;
    }
  }
  return false;
}

String _quoteAttrsScalar(String text) {
  if (!_needsAttrsQuoting(text)) {
    return text;
  }
  final buffer = StringBuffer('"');
  for (final rune in text.runes) {
    if (rune == 0x22) {
      buffer.write(r'\"');
    } else if (rune == 0x5C) {
      buffer.write(r'\\');
    } else if (rune == 0x07) {
      buffer.write(r'\a');
    } else if (rune == 0x08) {
      buffer.write(r'\b');
    } else if (rune == 0x09) {
      buffer.write(r'\t');
    } else if (rune == 0x0A) {
      buffer.write(r'\n');
    } else if (rune == 0x0B) {
      buffer.write(r'\v');
    } else if (rune == 0x0C) {
      buffer.write(r'\f');
    } else if (rune == 0x0D) {
      buffer.write(r'\r');
    } else if (rune < 0x20 || rune == 0x7F) {
      buffer.write('\\x${rune.toRadixString(16).padLeft(2, '0')}');
    } else if (_isNonPrinting(rune) ||
        (_isUnicodeWhitespace(rune) && rune != 0x20)) {
      if (rune <= 0xFFFF) {
        buffer.write('\\u${rune.toRadixString(16).padLeft(4, '0')}');
      } else {
        buffer.write('\\U${rune.toRadixString(16).padLeft(8, '0')}');
      }
    } else {
      buffer.writeCharCode(rune);
    }
  }
  buffer.write('"');
  return buffer.toString();
}

bool _isUnicodeWhitespace(int rune) {
  return (rune >= 0x09 && rune <= 0x0D) ||
      rune == 0x20 ||
      rune == 0x85 ||
      rune == 0xA0 ||
      rune == 0x1680 ||
      (rune >= 0x2000 && rune <= 0x200A) ||
      rune == 0x2028 ||
      rune == 0x2029 ||
      rune == 0x202F ||
      rune == 0x205F ||
      rune == 0x3000;
}

bool _isNonPrinting(int rune) {
  return rune < 0x20 ||
      (rune >= 0x7F && rune <= 0x9F) ||
      (rune >= 0x200B && rune <= 0x200F) ||
      (rune >= 0x202A && rune <= 0x202E) ||
      (rune >= 0x2060 && rune <= 0x206F) ||
      (rune >= 0xFE00 && rune <= 0xFE0F) ||
      rune == 0xFEFF ||
      (rune >= 0xFFF9 && rune <= 0xFFFB) ||
      (rune >= 0xE0000 && rune <= 0xE007F);
}
