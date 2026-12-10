import 'dart:io';

import 'docs_visuals/capture_scenarios.dart';
import 'docs_visuals/gif_encoder.dart';

Future<void> main(List<String> args) async {
  var outputDirectory = 'site/public/assets/forms';
  String? only;

  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--output-dir':
        if (i + 1 >= args.length) {
          stderr.writeln('--output-dir requires a value');
          exitCode = 64;
          return;
        }
        outputDirectory = args[++i];
      case '--only':
        if (i + 1 >= args.length) {
          stderr.writeln('--only requires a value');
          exitCode = 64;
          return;
        }
        only = args[++i];
      case '--help' || '-h':
        stdout.writeln(
          'Usage: dart run tool/generate_docs_visuals.dart '
          '[--output-dir path] [--only single|paginated|rotating]',
        );
        return;
      default:
        stderr.writeln('Unknown argument: ${args[i]}');
        exitCode = 64;
        return;
    }
  }

  final captureFactories = switch (only) {
    null => [captureSingleForm, capturePaginatedForm, captureRotatingForm],
    'single' => [captureSingleForm],
    'paginated' => [capturePaginatedForm],
    'rotating' => [captureRotatingForm],
    _ => null,
  };
  if (captureFactories == null) {
    stderr.writeln('--only must be single, paginated, or rotating');
    exitCode = 64;
    return;
  }

  for (final captureFactory in captureFactories) {
    final capture = await captureFactory();
    writeBehaviorGif(capture, outputDirectory);
    stdout.writeln(
      'generated $outputDirectory${Platform.pathSeparator}${capture.fileName}',
    );
  }
}
