import 'package:nocterm/nocterm.dart';

import '../ascii/ascii_chrome.dart';
import '../ascii/ascii_treatments.dart';
import '../core/form_action.dart';
import '../core/form_controller.dart';
import '../core/form_interaction.dart';
import '../core/form_scope.dart';
import '../pipeline/submission_feedback.dart';
import '../pipeline/submission_pipeline.dart';

/// Formats a review value. Return null to fall through to the next
/// formatter and ultimately the shared display fallback.
typedef FormReviewValueFormatter = String? Function(
  FormFieldView field,
  Object? value,
);

/// Builds one review row. Row construction is public so applications can
/// replace layout completely without copying Noctua internals.
typedef FormReviewRowBuilder = Component Function(
  BuildContext context,
  FormReviewRow row,
);

/// Splits review rows into labeled groups. Null group keys use the default
/// ungrouped presentation.
typedef FormReviewGrouping = Map<String?, List<FormReviewRow>> Function(
  List<FormReviewRow> rows,
);

/// Builds one group of review rows.
typedef FormReviewGroupBuilder = Component Function(
  BuildContext context,
  String? groupLabel,
  List<FormReviewRow> rows,
);

/// Rejects direct review components in user-supplied form body children.
///
/// Reviews are form-registered through the form `review` property so the
/// container owns their placement. This function is internal infrastructure
/// shared by the form implementations and hidden from the public export.
void validateNoChildFormReview(List<Component> children, String owner) {
  if (children.any((child) => child is FormReview)) {
    throw ArgumentError.value(
      children,
      'children',
      '$owner does not accept FormReview in children; pass it as the form review property',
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

/// Marks the one form-owned placement where a live review may appear.
///
/// This is internal infrastructure hidden from the public export. Because
/// forms wrap their entire subtree in [FormStructureScope], a review mounted
/// anywhere else inside a form can detect that it bypassed the `review` property even
/// when host layout components or custom wrappers hide it from shallow child
/// validation.
class FormReviewRegistrationScope extends InheritedComponent {
  const FormReviewRegistrationScope({required super.child});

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

const _compatibilityMaskedValue = '••••••••';
const _asciiMaskedValueLength = 8;
const _signatureBlank = '______________________';

/// One immutable row of display-ready review data.
///
/// ```dart
/// const FormReviewRow(
///   label: 'password',
///   value: 'secret',
///   displayValue: '••••••',
///   sensitive: true,
/// )
/// ```
///
/// In a fixed submission review [field] is null. In a live review it carries
/// the originating live field view used by Edit actions and live formatting:
///
/// ```dart
/// FormReviewRow(
///   label: 'password',
///   value: 'secret',
///   displayValue: '••••••',
///   sensitive: true,
///   field: controller.fieldViews.first,
/// )
/// ```
final class FormReviewRow {
  const FormReviewRow({
    required this.label,
    required this.value,
    required this.displayValue,
    required this.sensitive,
    this.field,
  });

  /// The label used in the submission map.
  final String label;

  /// The underlying live or fixed answer. Formatting never alters it.
  final Object? value;

  /// The one-line human representation shown by the default row.
  final String displayValue;

  /// Whether the row was marked sensitive by field metadata or host config.
  final bool sensitive;

  /// The live field view, or null for rows in a fixed submission review.
  final FormFieldView? field;
}

/// A composable review of form answers.
///
/// The live default constructor reads the enclosing form's ordered field
/// views and therefore reflects exactly what a submission snapshot would
/// contain at that moment. Register it with the form's `review` property;
/// forms reject reviews supplied as body children so the container owns
/// review placement. `PaginatedForm` appends it as a generated final
/// `Review` step, while `SingleForm` and `RotatingForm` render it after the
/// user-supplied active body. The `review` property accepts only live
/// reviews. [FormReview.fixed] reuses the same row presentation for a
/// submission map captured earlier and may be rendered outside a form.
///
/// ### Live review registered with a form
///
/// ```dart
/// PaginatedForm(
///   review: const FormReview(),
///   onSuccess: (values) => null,
///   fieldSets: const [],
/// )
/// ```
///
/// ### External controller (`controller`)
///
/// Supply [controller] when the review is not underneath the form's
/// [FormScope] but still needs to read that form's live field views:
///
/// ```dart
/// final controller = FormController();
///
/// FormReview(controller: controller)
/// ```
///
/// ### Heading (`heading`)
///
/// ```dart
/// const FormReview(heading: 'Confirm account details')
/// ```
///
/// Set [heading] to null to suppress the heading entirely:
///
/// ```dart
/// const FormReview(heading: null)
/// ```
///
/// ### Empty and masked values (`emptyMarker`, `maskedValue`)
///
/// ```dart
/// const FormReview(
///   emptyMarker: 'Not answered',
///   maskedValue: '[hidden]',
/// )
/// ```
///
/// ### Custom value formatting (`valueFormatter`)
///
/// Return null to fall through to field-specific and shared formatting:
///
/// ```dart
/// FormReview(
///   valueFormatter: (field, value) =>
///       value is DateTime ? value.toIso8601String() : null,
/// )
/// ```
///
/// ### Custom rows (`rowBuilder`)
///
/// ```dart
/// FormReview(
///   rowBuilder: (context, row) => Text(
///     '${row.label}: ${row.displayValue}',
///   ),
/// )
/// ```
///
/// ### Custom grouping (`groupRows`, `groupBuilder`)
///
/// ```dart
/// FormReview(
///   groupRows: (rows) {
///     final groups = <String?, List<FormReviewRow>>{};
///     for (final row in rows) {
///       final fieldSetIndex = row.field?.fieldSetIndex;
///       final group = fieldSetIndex == null
///           ? null
///           : 'Field set ${fieldSetIndex + 1}';
///       groups.putIfAbsent(group, () => []).add(row);
///     }
///     return groups;
///   },
///   groupBuilder: (context, groupLabel, rows) => Column(
///     children: [
///       Text(groupLabel ?? 'Answers'),
///       for (final row in rows) Text(row.displayValue),
///     ],
///   ),
/// )
/// ```
///
/// ### Context and sensitive labels (`contextLabel`, `sensitiveLabels`)
///
/// ```dart
/// const FormReview(
///   contextLabel: 'Production database migration',
///   sensitiveLabels: {'password', 'access token'},
/// )
/// ```
///
/// ### Field-set editing (`fieldSetEditing`, `editLabel`)
///
/// In a paginated review step, group rows by their source field set and
/// label the jump-back action:
///
/// ```dart
/// const FormReview(
///   fieldSetEditing: true,
///   editLabel: 'Change answers',
/// )
/// ```
///
/// ### Review-owned submission (`submitLabel`, `showsSubmissionStatus`)
///
/// When `submitLabel` is present the form suppresses its shell-provided
/// submit action so the review owns both submission feedback and the submit
/// control. In a paginated form this applies to the generated final review
/// step without requiring `FieldSet(ownsSubmitAction: true)`:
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
/// Use the fixed factory for a map captured by an earlier submission or by
/// application-owned persistence:
///
/// ```dart
/// FormReview.fixed(
///   values: const {'name': 'Ada', 'enabled': true},
///   heading: 'Submitted answers',
///   emptyMarker: 'Blank',
///   sensitiveLabels: {'access token'},
/// )
/// ```
class FormReview extends StatefulComponent {
  const FormReview({
    super.key,
    this.controller,
    this.heading = 'Review',
    this.emptyMarker = '(empty)',
    String? maskedValue,
    this.valueFormatter,
    this.rowBuilder,
    this.groupRows,
    this.groupBuilder,
    this.contextLabel,
    this.sensitiveLabels = const {},
    this.fieldSetEditing = false,
    this.editLabel = 'Edit',
    this.submitLabel,
    this.showsSubmissionStatus = false,
  }) : _maskedValue = maskedValue, // ignore: prefer_initializing_formals
       fixedValues = null;

  /// Creates a review for values captured in an earlier submission.
  factory FormReview.fixed({
    Key? key,
    required Map<String, Object?> values,
    String? heading = 'Review',
    String emptyMarker = '(empty)',
    String? maskedValue,
    FormReviewValueFormatter? valueFormatter,
    FormReviewRowBuilder? rowBuilder,
    FormReviewGrouping? groupRows,
    FormReviewGroupBuilder? groupBuilder,
    String? contextLabel,
    Set<String> sensitiveLabels = const {},
  }) {
    return FormReview._(
      key: key,
      fixedValues: Map.unmodifiable(Map<String, Object?>.of(values)),
      heading: heading,
      emptyMarker: emptyMarker,
      maskedValue: maskedValue,
      valueFormatter: valueFormatter,
      rowBuilder: rowBuilder,
      groupRows: groupRows,
      groupBuilder: groupBuilder,
      contextLabel: contextLabel,
      sensitiveLabels: sensitiveLabels,
    );
  }

  /// Whether a live review groups its rows by the field set each field
  /// belongs to and gives every group an [editLabel] action that jumps
  /// straight back to that field set via the enclosing controller.
  ///
  /// Inside a paginated form this turns the generated review step into a
  /// navigable summary: each earlier set shows its answers under its
  /// name plus an Edit action that returns the user to that set to fill
  /// in or correct values. Has no effect on fixed reviews.
  final bool fieldSetEditing;

  /// The label of the per-field-set jump-back action shown when
  /// [fieldSetEditing] is enabled.
  final String editLabel;

  /// When non-null, the review renders a [FormSubmitAction] with this
  /// label after its groups, so the submit button lives inside the
  /// review body. The form automatically suppresses its shell-provided
  /// submit when this label is present.
  final String? submitLabel;

  /// Whether the review renders and therefore owns the submit action.
  bool get ownsSubmitAction => submitLabel != null;

  /// Whether this live review hosts the enclosing form's submission
  /// pipeline feedback: busy status, cancellation, validation summary and
  /// focus actions, operational errors and retry, and success messages.
  ///
  /// Feedback renders after the answer groups and immediately before the
  /// review-hosted submit action when [submitLabel] is set. At most one live
  /// review per form may opt in; a second mounted opt-in is a configuration
  /// error. Without an opted-in review, feedback appears near the
  /// shell-provided Submit action. Hosts remain responsible for placing the
  /// review where it is visible. Fixed reviews never host feedback.
  final bool showsSubmissionStatus;

  const FormReview._({
    super.key,
    required this.fixedValues,
    required this.heading,
    required this.emptyMarker,
    required String? maskedValue,
    required this.valueFormatter,
    required this.rowBuilder,
    required this.groupRows,
    required this.groupBuilder,
    required this.contextLabel,
    required this.sensitiveLabels,
  }) : _maskedValue = maskedValue, // ignore: prefer_initializing_formals
       controller = null,
       fieldSetEditing = false,
       editLabel = 'Edit',
       submitLabel = null,
       showsSubmissionStatus = false;

  /// An explicitly supplied controller. When null, the nearest [FormScope]
  /// is used for live reviews.
  final FormController? controller;

  /// Fixed submission values, or null for a live review.
  final Map<String, Object?>? fixedValues;

  /// Heading text. Null suppresses the heading.
  final String? heading;

  /// Marker used for a null answer. Empty strings and empty collections get
  /// distinct type-qualified markers so they are not confused with `false`
  /// or zero.
  final String emptyMarker;

  /// Display mask for sensitive nonempty answers.
  ///
  /// When the constructor parameter is omitted this remains the Unicode
  /// compatibility mask outside an ASCII scope. Inside an ASCII scope the
  /// active skin supplies the default mask instead. An explicitly supplied
  /// value is host-controlled presentation and is always used unchanged.
  String get maskedValue => _maskedValue ?? _compatibilityMaskedValue;

  final String? _maskedValue;

  /// Host-supplied value formatting seam.
  final FormReviewValueFormatter? valueFormatter;

  /// Complete row-replacement seam.
  final FormReviewRowBuilder? rowBuilder;

  /// Optional grouping seam. Groups render in insertion order.
  final FormReviewGrouping? groupRows;

  /// Optional group presentation seam.
  final FormReviewGroupBuilder? groupBuilder;

  /// Context text such as the active field set name.
  final String? contextLabel;

  /// Labels treated as sensitive when no live field metadata is available,
  /// or as an additional host override in fixed reviews.
  final Set<String> sensitiveLabels;

  @override
  State<FormReview> createState() => _FormReviewState();
}

class _FormReviewState extends State<FormReview> {
  FormController? _controller;
  var _elementActive = true;
  SubmissionPipelineView? _pipeline;
  Object? _submissionSurface;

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
          context: 'while registering FormReview.showsSubmissionStatus',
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

  @override
  void didUpdateComponent(covariant FormReview oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (oldComponent.showsSubmissionStatus != component.showsSubmissionStatus) {
      _syncSubmissionSurface();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncSubmissionSurface();
    if (component.fixedValues != null) {
      return;
    }
    final controller = component.controller ?? FormScope.maybeOf(context);
    if (controller == _controller) {
      return;
    }
    _controller?.removeListener(_handleChanged);
    _controller = controller;
    controller?.addListener(_handleChanged);
  }

  @override
  void dispose() {
    _unregisterSubmissionSurface();
    _controller?.removeListener(_handleChanged);
    super.dispose();
  }

  void _handleChanged() {
    if (!mounted || !_elementActive) {
      return;
    }
    // Registrations made while descendants build (for example pipeline
    // feedback focus actions) must not dirty this already-built review
    // within the same build pass.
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

  String _emptyVariant(String kind) {
    return component.emptyMarker == '(empty)'
        ? '(empty $kind)'
        : '${component.emptyMarker} $kind';
  }

  String _formatScalar(Object? value) {
    if (value == null) {
      return component.emptyMarker;
    }
    if (value is String) {
      if (value.isEmpty) {
        return _emptyVariant('string');
      }
      return value.replaceAll('\n', ' / ');
    }
    if (value is Iterable) {
      if (value.isEmpty) {
        return _emptyVariant('collection');
      }
      return value.map((item) => item?.toString() ?? 'null').join(', ');
    }
    if (value is Map) {
      if (value.isEmpty) {
        return _emptyVariant('collection');
      }
      return value.entries
          .map((entry) => '${entry.key}: ${entry.value}')
          .join(', ');
    }
    return value.toString();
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

  String _maskedDisplayValue(BuildContext context) {
    final configuredMask = component._maskedValue;
    if (configuredMask != null) {
      return configuredMask;
    }
    final skin = AsciiChrome.skinOf(context);
    if (skin != null) {
      return skin.passwordMask * _asciiMaskedValueLength;
    }
    return _compatibilityMaskedValue;
  }

  FormReviewRow _liveRow(BuildContext context, FormFieldView field) {
    final value = field.value;
    final sensitive =
        field.isSensitive || component.sensitiveLabels.contains(field.label);
    final custom = sensitive
        ? null
        : (component.valueFormatter?.call(field, value) ??
              field.formatValue(value));
    final display = sensitive && _shouldMaskSensitive(value)
        ? _maskedDisplayValue(context)
        : (custom ?? _formatScalar(value));
    return FormReviewRow(
      label: field.label,
      value: value,
      displayValue: display,
      sensitive: sensitive,
      field: field,
    );
  }

  FormReviewRow _fixedRow(BuildContext context, String label, Object? value) {
    final sensitive = component.sensitiveLabels.contains(label);
    final pseudoField = FormFieldView(label: label, readValue: () => value);
    final custom = sensitive
        ? null
        : component.valueFormatter?.call(pseudoField, value);
    final display = sensitive && _shouldMaskSensitive(value)
        ? _maskedDisplayValue(context)
        : (custom ?? _formatScalar(value));
    return FormReviewRow(
      label: label,
      value: value,
      displayValue: display,
      sensitive: sensitive,
    );
  }

  Component _defaultRow(BuildContext context, FormReviewRow row) {
    final theme = TuiTheme.of(context);
    return Text(
      '${row.label}: ${row.displayValue}',
      style: TextStyle(color: theme.onSurface),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Component _defaultGroup(
    BuildContext context,
    String? groupLabel,
    List<FormReviewRow> rows,
  ) {
    final theme = TuiTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (groupLabel != null)
          Text(
            groupLabel,
            style: TextStyle(
              color: theme.secondary,
              fontWeight: FontWeight.bold,
            ),
          ),
        for (final row in rows)
          (component.rowBuilder ?? _defaultRow)(context, row),
      ],
    );
  }

  /// Returns the chrome for a Review Spine document when this review uses
  /// Noctua's default row and group presentation. Host replacement builders
  /// remain authoritative and receive neutral ASCII review chrome instead.
  AsciiChrome? _reviewSpineChrome(BuildContext context) {
    final chrome = AsciiChrome.maybeOf(context);
    if (chrome == null ||
        chrome.profile.shellTreatment != AsciiShellTreatment.reviewSpine ||
        component.rowBuilder != null ||
        component.groupBuilder != null) {
      return null;
    }
    return chrome;
  }

  int _reviewLabelWidth(List<FormReviewRow> rows) {
    var width = 0;
    for (final row in rows) {
      if (row.label.length > width) {
        width = row.label.length;
      }
    }
    return width;
  }

  Component _spineRow(
    BuildContext context,
    AsciiChrome chrome,
    FormReviewRow row,
    int labelWidth,
  ) {
    final theme = TuiTheme.of(context);
    return Text(
      '${row.label.padRight(labelWidth)} '
      '${chrome.skin.verticalDivider} ${row.displayValue}',
      style: TextStyle(color: theme.onSurface),
      softWrap: false,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Component _spineGroup(
    BuildContext context,
    AsciiChrome chrome,
    String? groupLabel,
    List<FormReviewRow> rows,
    int labelWidth,
  ) {
    final theme = TuiTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (groupLabel != null)
          chrome.horizontalRule(label: groupLabel, color: theme.secondary),
        for (final row in rows) _spineRow(context, chrome, row, labelWidth),
      ],
    );
  }

  /// Builds the decorative signature line. This is intentionally plain text:
  /// it is not a field, does not register a focus participant, and never
  /// contributes a signature key or value to the submission map.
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

  Component _reviewSpineDocument(
    BuildContext context,
    AsciiChrome chrome, {
    required String? headingText,
    required List<Component> children,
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
            children: children,
          ),
        ),
        ?_submissionFeedback,
        _signatureLine(context),
      ],
    );
  }

  Component? get _submissionFeedback => _hostsSubmissionStatus
      ? const SubmissionPipelineFeedback(
          placement: SubmissionFeedbackPlacement.review,
        )
      : null;

  @override
  Component build(BuildContext context) {
    if (FormStructureScope.maybeOf(context) != null &&
        !FormReviewRegistrationScope.isRegistered(context)) {
      throw StateError(
        'FormReview cannot be a child of a form; pass it as the form review property',
      );
    }
    final rows = <FormReviewRow>[];
    final fixed = component.fixedValues;
    if (fixed != null) {
      for (final entry in fixed.entries) {
        rows.add(_fixedRow(context, entry.key, entry.value));
      }
    } else {
      final controller = component.controller ?? FormScope.maybeOf(context);
      if (controller != null) {
        for (final field in controller.fieldViews) {
          rows.add(_liveRow(context, field));
        }
      }
    }

    final theme = TuiTheme.of(context);
    final heading = component.heading;
    final liveController = fixed == null
        ? (component.controller ?? FormScope.maybeOf(context))
        : null;
    final contextLabel =
        component.contextLabel ?? liveController?.activeFieldSetName;
    final headingText = heading == null
        ? null
        : contextLabel == null
        ? heading
        : '$heading ($contextLabel)';
    final reviewSpine = _reviewSpineChrome(context);
    final labelWidth = _reviewLabelWidth(rows);

    if (component.fieldSetEditing && fixed == null) {
      if (reviewSpine != null) {
        return _reviewSpineDocument(
          context,
          reviewSpine,
          headingText: headingText,
          children: _editableGroups(
            context,
            rows,
            liveController,
            useReviewSpine: true,
            labelWidth: labelWidth,
          ),
        );
      }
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
          ..._editableGroups(context, rows, liveController),
          ?_submissionFeedback,
          if (component.submitLabel case final label?)
            FormSubmitAction(label: label),
        ],
      );
    }

    final groups = component.groupRows?.call(rows) ?? {null: rows};
    if (reviewSpine != null) {
      return _reviewSpineDocument(
        context,
        reviewSpine,
        headingText: headingText,
        children: [
          for (final group in groups.entries)
            _spineGroup(
              context,
              reviewSpine,
              group.key,
              group.value,
              labelWidth,
            ),
        ],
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
        for (final group in groups.entries)
          (component.groupBuilder ?? _defaultGroup)(
            context,
            group.key,
            group.value,
          ),
        ?_submissionFeedback,
        if (component.submitLabel case final label?)
          FormSubmitAction(label: label),
      ],
    );
  }

  /// Groups live rows by their field set index, preserving row order, and
  /// renders each group with its field set name and a jump-back action.
  /// Rows whose field has no field set index form an unnamed tail group.
  List<Component> _editableGroups(
    BuildContext context,
    List<FormReviewRow> rows,
    FormController? controller, {
    bool useReviewSpine = false,
    int labelWidth = 0,
  }) {
    final names =
        FormStructureScope.maybeOf(context)?.describe().fieldSetNames ??
        const <String>[];
    final byIndex = <int?, List<FormReviewRow>>{};
    for (final row in rows) {
      byIndex.putIfAbsent(row.field?.fieldSetIndex, () => []).add(row);
    }
    return [
      for (final entry in byIndex.entries)
        _editableGroup(
          context,
          entry.key,
          entry.value,
          names,
          controller,
          useReviewSpine: useReviewSpine,
          labelWidth: labelWidth,
        ),
    ];
  }

  Component _editableGroup(
    BuildContext context,
    int? fieldSetIndex,
    List<FormReviewRow> rows,
    List<String> names,
    FormController? controller, {
    bool useReviewSpine = false,
    int labelWidth = 0,
  }) {
    final theme = TuiTheme.of(context);
    final name = fieldSetIndex != null && fieldSetIndex < names.length
        ? names[fieldSetIndex]
        : null;
    final header =
        name ??
        (fieldSetIndex != null ? 'Field set ${fieldSetIndex + 1}' : null);

    if (useReviewSpine) {
      final chrome = AsciiChrome.maybeOf(context)!;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (fieldSetIndex != null)
            Row(
              children: [
                if (header != null)
                  Expanded(
                    child: Text(
                      header,
                      style: TextStyle(
                        color: theme.secondary,
                        fontWeight: FontWeight.bold,
                      ),
                      softWrap: false,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  )
                else
                  const Spacer(),
                const SizedBox(width: 2),
                FormAction(
                  label: component.editLabel,
                  surface: FormActionSurface.canvas,
                  onActivated: () =>
                      controller?.setActiveFieldSet(fieldSetIndex, name),
                ),
              ],
            )
          else if (header != null)
            chrome.horizontalRule(label: header, color: theme.secondary),
          for (final row in rows) _spineRow(context, chrome, row, labelWidth),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (fieldSetIndex != null)
          Row(
            children: [
              if (header != null)
                Text(
                  header,
                  style: TextStyle(
                    color: theme.secondary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              const SizedBox(width: 2),
              FormAction(
                label: component.editLabel,
                surface: FormActionSurface.canvas,
                onActivated: () =>
                    controller?.setActiveFieldSet(fieldSetIndex, name),
              ),
            ],
          )
        else if (header != null)
          Text(
            header,
            style: TextStyle(
              color: theme.secondary,
              fontWeight: FontWeight.bold,
            ),
          ),
        for (final row in rows)
          (component.rowBuilder ?? _defaultRow)(context, row),
      ],
    );
  }
}
