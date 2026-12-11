import 'dart:io';

import 'docs_visuals/field_capture_scenarios.dart';
import 'docs_visuals/png_encoder.dart';

Future<void> main(List<String> args) async {
  var outputDirectory = 'site/public/assets/fields';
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
          'Usage: dart run tool/generate_field_visuals.dart '
          '[--output-dir path] [--only file-name-without-extension]',
        );
        return;
      default:
        stderr.writeln('Unknown argument: ${args[i]}');
        exitCode = 64;
        return;
    }
  }

  final selected = [
    for (final scenario in fieldScenarios)
      if (only == null || scenario.fileName == '$only.png') scenario,
  ];
  if (selected.isEmpty) {
    stderr.writeln('no scenario matched${only == null ? '' : ' --only $only'}');
    exitCode = 64;
    return;
  }

  for (final scenario in selected) {
    final image = await renderFieldScenario(scenario);
    writeFieldVisualPng(image, scenario.fileName, outputDirectory);
    stdout.writeln(
      'generated $outputDirectory${Platform.pathSeparator}${scenario.fileName}',
    );
  }
}
