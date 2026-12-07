import 'package:nocterm/nocterm.dart';

import '../core/form_controller.dart';
import '../core/form_scope.dart';

/// Formats a review value. Return null to fall through to the next
/// formatter and ultimately the shared display fallback.
typedef FormReviewValueFormatter = String? Function(
  FormFieldView field,
  Object? value,
);

/// Builds one review row. Row construction is public so applications can
/// replace layout completely without copying Vesper internals.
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

/// One immutable row of display-ready review data.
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
/// contain at that moment. It imposes no navigation workflow: hosts place it
/// in a page, entry, panel, or custom screen. [FormReview.fixed] reuses the
/// same row presentation for a submission map captured earlier.
class FormReview extends StatefulComponent {
  const FormReview({
    super.key,
    this.controller,
    this.heading = 'Review',
    this.emptyMarker = '(empty)',
    this.maskedValue = '••••••••',
    this.valueFormatter,
    this.rowBuilder,
    this.groupRows,
    this.groupBuilder,
    this.contextLabel,
    this.sensitiveLabels = const {},
  }) : fixedValues = null;

  /// Creates a review for values captured in an earlier submission.
  factory FormReview.fixed({
    Key? key,
    required Map<String, Object?> values,
    String? heading = 'Review',
    String emptyMarker = '(empty)',
    String maskedValue = '••••••••',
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

  const FormReview._({
    super.key,
    required this.fixedValues,
    required this.heading,
    required this.emptyMarker,
    required this.maskedValue,
    required this.valueFormatter,
    required this.rowBuilder,
    required this.groupRows,
    required this.groupBuilder,
    required this.contextLabel,
    required this.sensitiveLabels,
  }) : controller = null;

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
  final String maskedValue;

  /// Host-supplied value formatting seam.
  final FormReviewValueFormatter? valueFormatter;

  /// Complete row-replacement seam.
  final FormReviewRowBuilder? rowBuilder;

  /// Optional grouping seam. Groups render in insertion order.
  final FormReviewGrouping? groupRows;

  /// Optional group presentation seam.
  final FormReviewGroupBuilder? groupBuilder;

  /// Context text such as the active rotating entry name.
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
  void didChangeDependencies() {
    super.didChangeDependencies();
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
    _controller?.removeListener(_handleChanged);
    super.dispose();
  }

  void _handleChanged() {
    if (mounted && _elementActive) {
      setState(() {});
    }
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

  FormReviewRow _liveRow(FormFieldView field) {
    final value = field.value;
    final sensitive =
        field.isSensitive || component.sensitiveLabels.contains(field.label);
    final custom = sensitive
        ? null
        : (component.valueFormatter?.call(field, value) ??
              field.formatValue(value));
    final display = sensitive && _shouldMaskSensitive(value)
        ? component.maskedValue
        : (custom ?? _formatScalar(value));
    return FormReviewRow(
      label: field.label,
      value: value,
      displayValue: display,
      sensitive: sensitive,
      field: field,
    );
  }

  FormReviewRow _fixedRow(String label, Object? value) {
    final sensitive = component.sensitiveLabels.contains(label);
    final pseudoField = FormFieldView(label: label, readValue: () => value);
    final custom = sensitive
        ? null
        : component.valueFormatter?.call(pseudoField, value);
    final display = sensitive && _shouldMaskSensitive(value)
        ? component.maskedValue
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

  @override
  Component build(BuildContext context) {
    final rows = <FormReviewRow>[];
    final fixed = component.fixedValues;
    if (fixed != null) {
      for (final entry in fixed.entries) {
        rows.add(_fixedRow(entry.key, entry.value));
      }
    } else {
      final controller = component.controller ?? FormScope.maybeOf(context);
      if (controller != null) {
        for (final field in controller.fieldViews) {
          rows.add(_liveRow(field));
        }
      }
    }

    final groups = component.groupRows?.call(rows) ?? {null: rows};
    final theme = TuiTheme.of(context);
    final heading = component.heading;
    final liveController = fixed == null
        ? (component.controller ?? FormScope.maybeOf(context))
        : null;
    final contextLabel =
        component.contextLabel ?? liveController?.activeEntryName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (heading != null)
          Text(
            contextLabel == null ? heading : '$heading ($contextLabel)',
            style: TextStyle(color: theme.primary, fontWeight: FontWeight.bold),
          ),
        for (final group in groups.entries)
          (component.groupBuilder ?? _defaultGroup)(
            context,
            group.key,
            group.value,
          ),
      ],
    );
  }
}
