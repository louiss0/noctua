import 'package:image/image.dart' as img;
import 'package:nocterm/nocterm.dart' as tui;
import 'package:nocterm/nocterm_test.dart';

import 'font8x8.dart';

/// A stable cell-region crop shared by every frame in one behavior capture.
final class TerminalCrop {
  const TerminalCrop({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  final int left;
  final int top;
  final int width;
  final int height;
}

/// Renders terminal cells deterministically into a pixel-grid image.
///
/// The renderer deliberately uses a small bitmap font rather than depending on
/// fonts installed on the machine running the generator.
final class TerminalRenderer {
  const TerminalRenderer({this.padding = 8});

  static const cellWidth = 8;
  static const cellHeight = 16;

  final int padding;

  img.Image render(
    TerminalState state, {
    required tui.TuiThemeData theme,
    required TerminalCrop crop,
  }) {
    final image = img.Image(
      width: crop.width * cellWidth + padding * 2,
      height: crop.height * cellHeight + padding * 2,
      numChannels: 4,
    );
    final canvasColor = _color(theme.background, fallback: _rgb(0, 0, 0));
    img.fill(image, color: canvasColor);

    for (var row = 0; row < crop.height; row++) {
      for (var column = 0; column < crop.width; column++) {
        final terminalX = crop.left + column;
        final terminalY = crop.top + row;
        final cell = state.getCellAt(terminalX, terminalY);
        if (cell == null) {
          continue;
        }
        _renderCell(
          image,
          cell,
          x: padding + column * cellWidth,
          y: padding + row * cellHeight,
          theme: theme,
        );
      }
    }

    return image;
  }

  void _renderCell(
    img.Image image,
    tui.Cell cell, {
    required int x,
    required int y,
    required tui.TuiThemeData theme,
  }) {
    final defaultForeground = _color(
      theme.onBackground,
      fallback: _rgb(255, 255, 255),
    );
    final defaultBackground = _color(theme.background, fallback: _rgb(0, 0, 0));

    var foreground = _color(cell.style.color, fallback: defaultForeground);
    var background = _color(
      cell.style.backgroundColor,
      fallback: defaultBackground,
    );
    if (cell.style.reverse) {
      final temporary = foreground;
      foreground = background;
      background = temporary;
    }

    img.fillRect(
      image,
      x1: x,
      y1: y,
      x2: x + cellWidth - 1,
      y2: y + cellHeight - 1,
      color: background,
    );

    if (cell.char != ' ' && cell.char != '\u200B') {
      final glyph = cell.char.runes.isEmpty
          ? null
          : font8x8Glyph(cell.char.runes.first);
      if (glyph != null) {
        _drawGlyph(image, glyph, x: x, y: y, color: foreground);
        if (cell.style.fontWeight == tui.FontWeight.bold) {
          _drawGlyph(
            image,
            glyph,
            x: x + 1,
            y: y,
            color: foreground,
            clipRight: x + cellWidth - 1,
          );
        }
      } else {
        final fallback = font8x8Glyph(0x3F)!;
        _drawGlyph(image, fallback, x: x, y: y, color: foreground);
      }
    }

    final decoration = cell.style.decoration;
    if (decoration?.hasUnderline ?? false) {
      img.fillRect(
        image,
        x1: x,
        y1: y + cellHeight - 2,
        x2: x + cellWidth - 1,
        y2: y + cellHeight - 2,
        color: foreground,
      );
    }
    if (decoration?.hasLineThrough ?? false) {
      img.fillRect(
        image,
        x1: x,
        y1: y + cellHeight ~/ 2,
        x2: x + cellWidth - 1,
        y2: y + cellHeight ~/ 2,
        color: foreground,
      );
    }
  }

  void _drawGlyph(
    img.Image image,
    List<int> glyph, {
    required int x,
    required int y,
    required img.Color color,
    int? clipRight,
  }) {
    for (var glyphY = 0; glyphY < 8; glyphY++) {
      final bits = glyph[glyphY];
      for (var glyphX = 0; glyphX < 8; glyphX++) {
        if (((bits >> glyphX) & 1) == 0) {
          continue;
        }
        // Every source row is doubled vertically. That preserves the classic
        // terminal cell proportions while keeping the output deterministic.
        final pixelX = x + glyphX;
        if (clipRight != null && pixelX > clipRight) {
          continue;
        }
        final pixelY = y + glyphY * 2;
        _setPixelIfInside(image, pixelX, pixelY, color);
        _setPixelIfInside(image, pixelX, pixelY + 1, color);
      }
    }
  }

  void _setPixelIfInside(img.Image image, int x, int y, img.Color color) {
    if (x < 0 || x >= image.width || y < 0 || y >= image.height) {
      return;
    }
    image.setPixel(x, y, color);
  }

  img.Color _color(tui.Color? color, {required img.Color fallback}) {
    if (color == null || color.isDefault) {
      return fallback;
    }
    return _rgb(color.red, color.green, color.blue);
  }

  img.Color _rgb(int red, int green, int blue) {
    return img.ColorRgb8(red, green, blue);
  }
}
