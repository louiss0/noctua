import 'dart:io';

import 'package:test/test.dart';

void main() {
  group('example terminal hygiene', () {
    test('every example NoctermApp selects an explicit ambient theme', () {
      final exampleFiles =
          Directory('example')
              .listSync()
              .whereType<File>()
              .where((file) => file.path.endsWith('.dart'))
              .toList()
            ..sort((a, b) => a.path.compareTo(b.path));
      var checkedConstructors = 0;

      for (final file in exampleFiles) {
        final lines = file.readAsLinesSync();
        for (var index = 0; index < lines.length; index++) {
          if (!lines[index].contains('NoctermApp(')) {
            continue;
          }
          checkedConstructors++;
          final constructorStart = lines.skip(index).take(12).join('\n');
          expect(
            constructorStart,
            contains(RegExp(r'^\s+theme:', multiLine: true)),
            reason:
                '${file.path}:${index + 1} must select an explicit theme; '
                'automatic detection queries the terminal with OSC 11',
          );
        }
      }

      expect(checkedConstructors, greaterThan(0));
    });

    test('form examples do not shut down directly from submit callbacks', () {
      for (final path in [
        'example/noctua_example.dart',
        'example/themed_single_form_examples.dart',
        'example/questionnaire_example.dart',
        'example/registration_example.dart',
        'example/paginated_structure_theme_example.dart',
        'example/rotating_form_example.dart',
        'example/rotating_workflows_example.dart',
        'example/ascii_form_example.dart',
        'example/ascii_component_treatments_example.dart',
        'example/ascii_workflow_example.dart',
      ]) {
        expect(
          File(path).readAsStringSync().contains('shutdownApp'),
          isFalse,
          reason:
              '$path should use SubmissionSession; immediate shutdown exits '
              'the process before post-runApp output code can execute',
        );
      }
    });

    for (final path in [
      'example/rotating_form_example.dart',
      'example/rotating_workflows_example.dart',
    ]) {
      test('$path does not write stderr while the TUI is active', () {
        final source = File(path).readAsStringSync();
        final runAppStart = source.indexOf('await runApp(');

        expect(runAppStart, greaterThanOrEqualTo(0));
        expect(
          source.indexOf('stderr.writeln', runAppStart),
          -1,
          reason:
              'external stderr writes bypass the renderer and can corrupt '
              'the alternate screen',
        );
      });
    }
  });
}
