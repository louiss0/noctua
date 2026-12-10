import 'dart:io';

import 'package:image/image.dart' as img;

import 'capture_scenarios.dart';

/// Crops every frame to one shared content bounding box and writes an
/// infinitely looping GIF.
void writeBehaviorGif(BehaviorCapture capture, String outputDirectory) {
  if (capture.frames.length != capture.frameDurations.length) {
    throw ArgumentError('frame and duration counts differ');
  }
  if (capture.frames.isEmpty) {
    throw ArgumentError('at least one frame is required');
  }

  final crop = _sharedCrop(capture.frames);
  final croppedFrames = [
    for (final frame in capture.frames)
      img.copyCrop(
        frame,
        x: crop.left,
        y: crop.top,
        width: crop.width,
        height: crop.height,
      ),
  ];

  final animation = croppedFrames.first;
  animation.frameType = img.FrameType.animation;
  animation.loopCount = 0;
  animation.frameDuration = capture.frameDurations.first;
  for (var i = 1; i < croppedFrames.length; i++) {
    final frame = croppedFrames[i];
    frame.frameDuration = capture.frameDurations[i];
    animation.addFrame(frame);
  }

  final bytes = img.GifEncoder(
    quantizerType: img.QuantizerType.octree,
    dither: img.DitherKernel.none,
  ).encode(animation);
  final outputFile = File(
    '$outputDirectory${Platform.pathSeparator}${capture.fileName}',
  );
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

_CropBox _sharedCrop(List<img.Image> frames) {
  final first = frames.first;
  final background = first.getPixel(0, 0);
  final backgroundKey = _pixelKey(background);

  var left = first.width;
  var top = first.height;
  var right = 0;
  var bottom = 0;
  var found = false;

  for (final frame in frames) {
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
  }

  if (!found) {
    return _CropBox(left: 0, top: 0, width: first.width, height: first.height);
  }

  const margin = 8;
  left = (left - margin).clamp(0, first.width - 1);
  top = (top - margin).clamp(0, first.height - 1);
  right = (right + margin).clamp(1, first.width);
  bottom = (bottom + margin).clamp(1, first.height);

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
