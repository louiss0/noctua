import 'package:nocterm/nocterm.dart';

/// The horizontal extent of a form shell within the available width.
enum FormWidth {
  /// 60% of the available width.
  compact(0.60),

  /// 80% of the available width.
  wide(0.80),

  /// The full available width.
  full(1.0);

  const FormWidth(this.fraction);

  /// The fraction of the available width this state occupies.
  final double fraction;

  /// Resolves this width state against [availableWidth].
  double resolve(double availableWidth) {
    if (!availableWidth.isFinite) {
      return availableWidth;
    }
    return (availableWidth * fraction).floorToDouble();
  }
}

/// Immutable body-and-action layout configuration shared by all form
/// structures.
///
/// Layout intentionally carries arrangement information only. Structural
/// themes decide where chrome and action regions exist; this configuration
/// controls padding, alignment, and automatic spacing within body content,
/// plus the alignment of actions inside the structure-provided action
/// region.
///
/// ```dart
/// const FormLayout(
///   padding: EdgeInsets.symmetric(horizontal: 1),
///   horizontalAlignment: CrossAxisAlignment.start,
///   verticalAlignment: MainAxisAlignment.start,
///   spacing: 0,
///   actionAlignment: MainAxisAlignment.center,
/// )
/// ```
final class FormLayout {
  const FormLayout({
    this.padding = const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
    this.horizontalAlignment = CrossAxisAlignment.start,
    this.verticalAlignment = MainAxisAlignment.start,
    this.spacing = 1,
    this.actionAlignment,
  }) : assert(
         spacing == null || spacing >= 0,
         'spacing must be null or non-negative',
       );

  /// Inner padding around composed body content.
  final EdgeInsets padding;

  /// Horizontal alignment of direct body children inside the composed body.
  final CrossAxisAlignment horizontalAlignment;

  /// Vertical alignment of body content when the body receives bounded
  /// height. Intrinsically sized bodies have no extra vertical space and
  /// therefore behave as start-aligned.
  final MainAxisAlignment verticalAlignment;

  /// Automatic vertical rows inserted between direct body children. A null
  /// value disables automatic gaps entirely.
  final int? spacing;

  /// Alignment of actions inside the structure-provided action region.
  ///
  /// Null preserves the form structure's existing action arrangement.
  final MainAxisAlignment? actionAlignment;

  static const Object _unset = Object();

  /// Creates a copy with selected properties replaced.
  ///
  /// Nullable properties can be reset by explicitly passing null; omitting
  /// them preserves the current value.
  ///
  /// ```dart
  /// const base = FormLayout();
  /// final compact = base.copyWith(
  ///   padding: EdgeInsets.zero,
  ///   horizontalAlignment: CrossAxisAlignment.start,
  ///   verticalAlignment: MainAxisAlignment.start,
  ///   spacing: 0,
  ///   actionAlignment: MainAxisAlignment.end,
  /// );
  /// ```
  FormLayout copyWith({
    EdgeInsets? padding,
    CrossAxisAlignment? horizontalAlignment,
    MainAxisAlignment? verticalAlignment,
    Object? spacing = _unset,
    Object? actionAlignment = _unset,
  }) {
    return FormLayout(
      padding: padding ?? this.padding,
      horizontalAlignment: horizontalAlignment ?? this.horizontalAlignment,
      verticalAlignment: verticalAlignment ?? this.verticalAlignment,
      spacing: identical(spacing, _unset) ? this.spacing : spacing as int?,
      actionAlignment: identical(actionAlignment, _unset)
          ? this.actionAlignment
          : actionAlignment as MainAxisAlignment?,
    );
  }

  bool _samePadding(EdgeInsets other) {
    return padding.left == other.left &&
        padding.top == other.top &&
        padding.right == other.right &&
        padding.bottom == other.bottom;
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is FormLayout &&
            other._samePadding(padding) &&
            other.horizontalAlignment == horizontalAlignment &&
            other.verticalAlignment == verticalAlignment &&
            other.spacing == spacing &&
            other.actionAlignment == actionAlignment;
  }

  @override
  int get hashCode => Object.hash(
    padding.left,
    padding.top,
    padding.right,
    padding.bottom,
    horizontalAlignment,
    verticalAlignment,
    spacing,
    actionAlignment,
  );
}

/// Shared implementation of [FormLayout] body arrangement.
///
/// Forms route their direct user-supplied body children through this
/// component rather than copying padding and spacing logic into each form
/// structure.
///
/// ```dart
/// FormBodyLayout(
///   layout: const FormLayout(spacing: 1),
///   feedback: const Text('Correct the highlighted answers.'),
///   trailing: const FormSubmitAction(label: 'Save'),
///   children: const [TextInput(label: 'name')],
/// )
/// ```
class FormBodyLayout extends StatelessComponent {
  const FormBodyLayout({
    super.key,
    required this.layout,
    required this.children,
    this.feedback,
    this.trailing,
  });

  /// The arrangement applied to [children].
  final FormLayout layout;

  /// Direct user-supplied body children in display order.
  final List<Component> children;

  /// Structure-supplied feedback placed after [children] and before
  /// [trailing]. Automatic spacing is not inserted before it; the feedback
  /// supplies its own separation when visible.
  final Component? feedback;

  /// An action or other structure-supplied trailing child. Automatic
  /// spacing is not inserted before it because it is not a direct user
  /// body child.
  final Component? trailing;

  @override
  Component build(BuildContext context) {
    final spacing = layout.spacing;
    return Padding(
      padding: layout.padding,
      child: Column(
        crossAxisAlignment: layout.horizontalAlignment,
        mainAxisAlignment: layout.verticalAlignment,
        children: [
          for (var index = 0; index < children.length; index++) ...[
            if (spacing != null && index > 0 && spacing > 0)
              SizedBox(height: spacing.toDouble()),
            children[index],
          ],
          ?feedback,
          ?trailing,
        ],
      ),
    );
  }
}
