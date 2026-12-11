import 'dart:io';

import 'package:image/image.dart' as img;

/// Crops one rendered terminal frame to its content and writes a static PNG.
void writeFieldVisualPng(
  img.Image frame,
  String fileName,
  String outputDirectory,
) {
  final crop = _contentCrop(frame);
  final cropped = img.copyCrop(
    frame,
    x: crop.left,
    y: crop.top,
    width: crop.width,
    height: crop.height,
  );
  final bytes = img.encodePng(cropped);

  final outputFile = File('$outputDirectory${Platform.pathSeparator}$fileName');
  outputFile.createSync(recursive: true);
  outputFile.writeAsBytesSync(bytes, flush: true);
}

final class _CropBox {
  const _CropBox({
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

_CropBox _contentCrop(img.Image frame) {
  final background = frame.getPixel(0, 0);
  final backgroundKey = _pixelKey(background);

  var left = frame.width;
  var top = frame.height;
  var right = 0;
  var bottom = 0;
  var found = false;

  for (var y = 0; y < frame.height; y++) {
    for (var x = 0; x < frame.width; x++) {
      if (_pixelKey(frame.getPixel(x, y)) == backgroundKey) {
        continue;
      }
      found = true;
      if (x < left) left = x;
      if (y < top) top = y;
      if (x + 1 > right) right = x + 1;
      if (y + 1 > bottom) bottom = y + 1;
    }
  }

  if (!found) {
    return _CropBox(left: 0, top: 0, width: frame.width, height: frame.height);
  }

  const margin = 8;
  left = (left - margin).clamp(0, frame.width - 1);
  top = (top - margin).clamp(0, frame.height - 1);
  right = (right + margin).clamp(1, frame.width);
  bottom = (bottom + margin).clamp(1, frame.height);

  return _CropBox(
    left: left,
    top: top,
    width: right - left,
    height: bottom - top,
  );
}

int _pixelKey(img.Pixel pixel) {
  return (pixel.r.toInt() << 16) |
      (pixel.g.toInt() << 8) |
      pixel.b.toInt() |
      (pixel.a.toInt() << 24);
}
