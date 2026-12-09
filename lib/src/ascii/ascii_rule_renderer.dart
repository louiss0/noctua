import 'package:nocterm/nocterm.dart';

/// Builds one horizontal printable-ASCII rule with exact terminal-cell width.
///
/// Junction behavior is explicit and deterministic. Composition starts with
/// the repeated rule, then applies [leadingJoint] and [trailingJoint], then
/// any exact-position [joints], and finally the label interrupt. There is no
/// Unicode box-line inference or merging. In a one-cell rule the trailing
/// endpoint wins over the leading endpoint unless an explicit joint occupies
/// the same cell; a label always wins for the cells it visibly occupies.
String buildAsciiHorizontalRule({
  required int width,
  required String glyph,
  String? label,
  TitleAlignment labelAlignment = TitleAlignment.left,
  String ellipsis = '...',
  String? leadingJoint,
  String? trailingJoint,
  Map<int, String>? joints,
}) {
  if (width <= 0) return '';

  final cells = List<String>.filled(width, glyph);
  if (leadingJoint != null && leadingJoint.isNotEmpty) {
    cells[0] = leadingJoint[0];
  }
  if (trailingJoint != null && trailingJoint.isNotEmpty) {
    cells[width - 1] = trailingJoint[0];
  }
  if (joints != null) {
    for (final joint in joints.entries) {
      if (joint.key >= 0 && joint.key < width && joint.value.isNotEmpty) {
        cells[joint.key] = joint.value[0];
      }
    }
  }

  final rawLabel = label;
  if (rawLabel == null || rawLabel.isEmpty || width < 6) {
    return cells.join();
  }

  // A labeled rule always keeps at least one repeated glyph on both sides
  // when the label fits. If even a truncated label cannot fit honestly, the
  // plain rule is more legible than clipped punctuation.
  final maxDisplayWidth = width - 2;
  var displayLabel = ' $rawLabel ';
  if (displayLabel.length > maxDisplayWidth) {
    final maxTextWidth = maxDisplayWidth - 2;
    final truncationWidth = maxTextWidth - ellipsis.length;
    if (truncationWidth <= 0) {
      return cells.join();
    }
    displayLabel = ' ${rawLabel.substring(0, truncationWidth)}$ellipsis ';
  }
  if (displayLabel.length > width - 2) {
    return cells.join();
  }

  final remaining = width - displayLabel.length;
  final before = switch (labelAlignment) {
    TitleAlignment.left => 1,
    TitleAlignment.center => remaining ~/ 2,
    TitleAlignment.right => remaining - 1,
  };
  if (before < 1 || before + displayLabel.length > width - 1) {
    return cells.join();
  }

  for (var index = 0; index < displayLabel.length; index++) {
    cells[before + index] = displayLabel[index];
  }
  return cells.join();
}

/// Internal width-filling ASCII divider/rule component.
///
/// Nocterm's ASCII divider is sufficient for unadorned rules in some places,
/// but this component centralizes strict width repetition, labeled rules, and
/// explicit endpoint/joint composition for Noctua-owned chrome. It is not
/// exported as public API.
class AsciiRuleRenderer extends StatelessComponent {
  const AsciiRuleRenderer({
    super.key,
    required this.glyph,
    required this.color,
    this.direction = Axis.horizontal,
    this.width,
    this.height,
    this.label,
    this.labelAlignment = TitleAlignment.left,
    this.ellipsis = '...',
    this.leadingJoint,
    this.trailingJoint,
    this.joints,
  });

  final String glyph;
  final Color color;
  final Axis direction;
  final double? width;
  final double? height;
  final String? label;
  final TitleAlignment labelAlignment;
  final String ellipsis;
  final String? leadingJoint;
  final String? trailingJoint;
  final Map<int, String>? joints;

  @override
  Component build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (direction == Axis.horizontal) {
          final fallbackWidth = (label?.length ?? 0) + 4;
          final constraintWidth = constraints.hasBoundedWidth
              ? constraints.maxWidth.floor()
              : fallbackWidth;
          final cellWidth = (width?.floor() ?? constraintWidth).clamp(
            1,
            1 << 30,
          );
          final rule = buildAsciiHorizontalRule(
            width: cellWidth,
            glyph: glyph,
            label: label,
            labelAlignment: labelAlignment,
            ellipsis: ellipsis,
            leadingJoint: leadingJoint,
            trailingJoint: trailingJoint,
            joints: joints,
          );
          return Text(
            rule,
            softWrap: false,
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: TextStyle(color: color),
          );
        }

        final constraintHeight = constraints.hasBoundedHeight
            ? constraints.maxHeight.floor()
            : 1;
        final cellHeight = (height?.floor() ?? constraintHeight).clamp(
          1,
          1 << 30,
        );
        final cells = List<String>.filled(cellHeight, glyph);
        if (leadingJoint != null && leadingJoint!.isNotEmpty) {
          cells[0] = leadingJoint![0];
        }
        if (trailingJoint != null && trailingJoint!.isNotEmpty) {
          cells[cellHeight - 1] = trailingJoint![0];
        }
        return Text(
          cells.join('\n'),
          softWrap: false,
          maxLines: cellHeight,
          overflow: TextOverflow.clip,
          style: TextStyle(color: color),
        );
      },
    );
  }
}
