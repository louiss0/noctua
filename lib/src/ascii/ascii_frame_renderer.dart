// Nocterm does not export TerminalCanvas through its public barrel, but a
// RenderObject paint override must name it. Importing the type is not a fork
// or patch: all rendering primitives and behavior remain upstream-owned.
// ignore_for_file: implementation_imports, prefer_initializing_formals

import 'package:nocterm/nocterm.dart';
import 'package:nocterm/src/framework/terminal_canvas.dart';

import 'ascii_control_border_arrangement.dart';
import 'ascii_frame_glyphs.dart';

/// Internal component that paints printable-ASCII frame chrome around a child.
///
/// This type is deliberately not exported from `noctua.dart`. Public behavior
/// is composed through field, form, review, validation, and workflow
/// components rather than through a parallel rendering API.
class AsciiFrameRenderer extends SingleChildRenderObjectComponent {
  const AsciiFrameRenderer({
    super.key,
    required this.glyphs,
    required this.arrangement,
    required this.color,
    this.backgroundColor,
    this.padding = EdgeInsets.zero,
    this.width,
    this.height,
    this.expandWidth = false,
    this.title,
    this.titleAlignment = TitleAlignment.left,
    this.titleStyle,
    this.ellipsis = '...',
    super.child,
  });

  final AsciiFrameGlyphs glyphs;
  final AsciiControlBorderArrangement arrangement;
  final Color color;
  final Color? backgroundColor;
  final EdgeInsets padding;
  final double? width;
  final double? height;
  final bool expandWidth;
  final String? title;
  final TitleAlignment titleAlignment;
  final TextStyle? titleStyle;
  final String ellipsis;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return RenderAsciiFrame(
      glyphs: glyphs,
      arrangement: arrangement,
      color: color,
      backgroundColor: backgroundColor,
      padding: padding,
      frameWidth: width,
      frameHeight: height,
      expandWidth: expandWidth,
      title: title,
      titleAlignment: titleAlignment,
      titleStyle: titleStyle,
      ellipsis: ellipsis,
    );
  }

  @override
  void updateRenderObject(BuildContext context, RenderAsciiFrame renderObject) {
    renderObject
      ..glyphs = glyphs
      ..arrangement = arrangement
      ..color = color
      ..backgroundColor = backgroundColor
      ..padding = padding
      ..frameWidth = width
      ..frameHeight = height
      ..expandWidth = expandWidth
      ..title = title
      ..titleAlignment = titleAlignment
      ..titleStyle = titleStyle
      ..ellipsis = ellipsis;
  }
}

/// Render object behind [AsciiFrameRenderer].
class RenderAsciiFrame extends RenderObject
    with RenderObjectWithChildMixin<RenderObject> {
  RenderAsciiFrame({
    required AsciiFrameGlyphs glyphs,
    required AsciiControlBorderArrangement arrangement,
    required Color color,
    Color? backgroundColor,
    EdgeInsets padding = EdgeInsets.zero,
    double? frameWidth,
    double? frameHeight,
    bool expandWidth = false,
    String? title,
    TitleAlignment titleAlignment = TitleAlignment.left,
    TextStyle? titleStyle,
    String ellipsis = '...',
  }) : _glyphs = glyphs,
       _arrangement = arrangement,
       _color = color,
       _backgroundColor = backgroundColor,
       _padding = padding,
       _frameWidth = frameWidth,
       _frameHeight = frameHeight,
       _expandWidth = expandWidth,
       _title = title,
       _titleAlignment = titleAlignment,
       _titleStyle = titleStyle,
       _ellipsis = ellipsis;

  AsciiFrameGlyphs _glyphs;
  AsciiFrameGlyphs get glyphs => _glyphs;
  set glyphs(AsciiFrameGlyphs value) {
    if (_glyphs == value) return;
    _glyphs = value;
    markNeedsPaint();
  }

  AsciiControlBorderArrangement _arrangement;
  AsciiControlBorderArrangement get arrangement => _arrangement;
  set arrangement(AsciiControlBorderArrangement value) {
    if (_arrangement == value) return;
    _arrangement = value;
    markNeedsLayout();
  }

  Color _color;
  Color get color => _color;
  set color(Color value) {
    if (_color == value) return;
    _color = value;
    markNeedsPaint();
  }

  Color? _backgroundColor;
  Color? get backgroundColor => _backgroundColor;
  set backgroundColor(Color? value) {
    if (_backgroundColor == value) return;
    _backgroundColor = value;
    markNeedsPaint();
  }

  EdgeInsets _padding;
  EdgeInsets get padding => _padding;
  set padding(EdgeInsets value) {
    if (_padding == value) return;
    _padding = value;
    markNeedsLayout();
  }

  double? _frameWidth;
  double? get frameWidth => _frameWidth;
  set frameWidth(double? value) {
    if (_frameWidth == value) return;
    _frameWidth = value;
    markNeedsLayout();
  }

  double? _frameHeight;
  double? get frameHeight => _frameHeight;
  set frameHeight(double? value) {
    if (_frameHeight == value) return;
    _frameHeight = value;
    markNeedsLayout();
  }

  bool _expandWidth;
  bool get expandWidth => _expandWidth;
  set expandWidth(bool value) {
    if (_expandWidth == value) return;
    _expandWidth = value;
    markNeedsLayout();
  }

  String? _title;
  String? get title => _title;
  set title(String? value) {
    if (_title == value) return;
    _title = value;
    markNeedsPaint();
  }

  TitleAlignment _titleAlignment;
  TitleAlignment get titleAlignment => _titleAlignment;
  set titleAlignment(TitleAlignment value) {
    if (_titleAlignment == value) return;
    _titleAlignment = value;
    markNeedsPaint();
  }

  TextStyle? _titleStyle;
  TextStyle? get titleStyle => _titleStyle;
  set titleStyle(TextStyle? value) {
    if (_titleStyle == value) return;
    _titleStyle = value;
    markNeedsPaint();
  }

  String _ellipsis;
  String get ellipsis => _ellipsis;
  set ellipsis(String value) {
    if (_ellipsis == value) return;
    _ellipsis = value;
    markNeedsPaint();
  }

  bool get _hasTop => arrangement == AsciiControlBorderArrangement.fullBox;

  bool get _hasBottom =>
      arrangement == AsciiControlBorderArrangement.fullBox ||
      arrangement == AsciiControlBorderArrangement.underlineOnly;

  bool get _hasLeft =>
      arrangement == AsciiControlBorderArrangement.fullBox ||
      arrangement == AsciiControlBorderArrangement.leftRail ||
      arrangement == AsciiControlBorderArrangement.pairedSideRails;

  bool get _hasRight =>
      arrangement == AsciiControlBorderArrangement.fullBox ||
      arrangement == AsciiControlBorderArrangement.rightRail ||
      arrangement == AsciiControlBorderArrangement.pairedSideRails;

  double get _leftInset => (_hasLeft ? 1 : 0) + padding.left;
  double get _topInset => (_hasTop ? 1 : 0) + padding.top;
  double get _rightInset => (_hasRight ? 1 : 0) + padding.right;
  double get _bottomInset => (_hasBottom ? 1 : 0) + padding.bottom;
  double get _horizontalInset => _leftInset + _rightInset;
  double get _verticalInset => _topInset + _bottomInset;

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! BoxParentData) {
      child.parentData = BoxParentData();
    }
  }

  @override
  void performLayout() {
    var outerWidth = frameWidth;
    if (outerWidth == null && expandWidth && constraints.hasBoundedWidth) {
      outerWidth = constraints.maxWidth;
    }
    final outerHeight = frameHeight;

    if (child == null) {
      size = constraints.constrain(
        Size(outerWidth ?? _horizontalInset, outerHeight ?? _verticalInset),
      );
      return;
    }

    final deflated = constraints.deflate(
      EdgeInsets.only(
        left: _leftInset,
        top: _topInset,
        right: _rightInset,
        bottom: _bottomInset,
      ),
    );

    var childMaxWidth = deflated.maxWidth;
    if (outerWidth != null) {
      childMaxWidth = (outerWidth - _horizontalInset).clamp(
        0.0,
        double.infinity,
      );
    }
    var childMaxHeight = deflated.maxHeight;
    if (outerHeight != null) {
      childMaxHeight = (outerHeight - _verticalInset).clamp(
        0.0,
        double.infinity,
      );
    }

    child!.layout(
      BoxConstraints(
        minWidth: 0,
        maxWidth: childMaxWidth,
        minHeight: 0,
        maxHeight: childMaxHeight,
      ),
      parentUsesSize: true,
    );

    final childParentData = child!.parentData as BoxParentData;
    childParentData.offset = Offset(_leftInset, _topInset);

    size = constraints.constrain(
      Size(
        outerWidth ?? child!.size.width + _horizontalInset,
        outerHeight ?? child!.size.height + _verticalInset,
      ),
    );
  }

  @override
  void paint(TerminalCanvas canvas, Offset offset) {
    super.paint(canvas, offset);
    if (!size.width.isFinite || !size.height.isFinite) return;

    final rect = Rect.fromLTWH(offset.dx, offset.dy, size.width, size.height);
    final background = backgroundColor;
    if (background != null) {
      canvas.fillRect(rect, ' ', style: TextStyle(backgroundColor: background));
    }

    if (child != null) {
      final childParentData = child!.parentData as BoxParentData;
      child!.paintWithContext(canvas, offset + childParentData.offset);
    }

    _paintFrame(canvas, offset);
  }

  void _paintFrame(TerminalCanvas canvas, Offset offset) {
    final left = offset.dx.round();
    final top = offset.dy.round();
    final right = (offset.dx + size.width).round() - 1;
    final bottom = (offset.dy + size.height).round() - 1;
    if (right < left || bottom < top) return;

    final style = TextStyle(color: color, backgroundColor: backgroundColor);
    final width = right - left + 1;

    if (_hasTop) {
      final line = _horizontalLine(width, top: true);
      canvas.drawText(
        Offset(left.toDouble(), top.toDouble()),
        line,
        style: style,
      );
      _paintTitle(canvas, left, top, width);
    }

    if (_hasBottom && bottom != top) {
      final line = _horizontalLine(width, top: false);
      canvas.drawText(
        Offset(left.toDouble(), bottom.toDouble()),
        line,
        style: style,
      );
    }

    final verticalTop = top + (_hasTop ? 1 : 0);
    final verticalBottom = bottom - (_hasBottom ? 1 : 0);
    if (_hasLeft) {
      for (var y = verticalTop; y <= verticalBottom; y++) {
        canvas.drawText(
          Offset(left.toDouble(), y.toDouble()),
          glyphs.vertical,
          style: style,
        );
      }
    }
    if (_hasRight && right != left) {
      for (var y = verticalTop; y <= verticalBottom; y++) {
        canvas.drawText(
          Offset(right.toDouble(), y.toDouble()),
          glyphs.vertical,
          style: style,
        );
      }
    }
  }

  String _horizontalLine(int width, {required bool top}) {
    if (width <= 0) return '';
    if (width == 1) {
      if (arrangement == AsciiControlBorderArrangement.underlineOnly) {
        return glyphs.horizontal;
      }
      return top ? glyphs.topLeft : glyphs.bottomLeft;
    }

    final horizontal = glyphs.horizontal * (width - 2);
    final left = top
        ? (_hasLeft ? glyphs.topLeft : glyphs.horizontal)
        : (_hasLeft ? glyphs.bottomLeft : glyphs.horizontal);
    final right = top
        ? (_hasRight ? glyphs.topRight : glyphs.horizontal)
        : (_hasRight ? glyphs.bottomRight : glyphs.horizontal);
    return left + horizontal + right;
  }

  void _paintTitle(TerminalCanvas canvas, int left, int top, int width) {
    final rawTitle = title;
    if (rawTitle == null || rawTitle.isEmpty || width < 6) return;

    final contentWidth = width - 2;
    final maxDisplayWidth = contentWidth - 2;
    if (maxDisplayWidth <= 2) return;

    var displayTitle = ' $rawTitle ';
    if (displayTitle.length > maxDisplayWidth) {
      final maxTextWidth = maxDisplayWidth - 2;
      final truncationWidth = maxTextWidth - ellipsis.length;
      if (truncationWidth <= 0) return;
      displayTitle = ' ${rawTitle.substring(0, truncationWidth)}$ellipsis ';
    }
    if (displayTitle.length > contentWidth) return;

    final remaining = contentWidth - displayTitle.length;
    final before = switch (titleAlignment) {
      TitleAlignment.left => 1,
      TitleAlignment.center => remaining ~/ 2,
      TitleAlignment.right => remaining - 1,
    };
    if (before < 0 || before + displayTitle.length > contentWidth) return;

    final start = left + 1 + before;
    final effectiveTitleStyle = (titleStyle ?? TextStyle(color: color))
        .copyWith(backgroundColor: backgroundColor);
    canvas.drawText(
      Offset(start.toDouble(), top.toDouble()),
      displayTitle,
      style: effectiveTitleStyle,
    );
  }

  @override
  bool hitTestChildren(HitTestResult result, {required Offset position}) {
    if (child != null) {
      final childParentData = child!.parentData as BoxParentData;
      final childPosition = position - childParentData.offset;
      return child!.hitTest(result, position: childPosition);
    }
    return false;
  }
}
