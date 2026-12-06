import 'dart:convert';
import 'dart:io';

import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';

/// A rotating form switching between unrelated mini-workflows.
///
/// The entries are deliberately not steps of one process: Deploy, Incident,
/// and Retro are independent workflows a terminal user jumps between, and
/// switching discards the outgoing workflow's answers. Each entry also
/// overrides a different part of the shell — structure theme, width, Submit
/// label, and ambient color theme — so every switch visibly rearranges,
/// resizes, and recolors the navigation chrome, not just the body.
///
/// ```sh
/// dart run example/rotating_workflows_example.dart
/// ```
Future<void> main() async {
  RotatingFormSubmission? submission;
  await runApp(
    NoctermApp(
      title: 'Workflow switcher',
      child: RotatingForm(
        width: RotatingFormWidth.full,
        structureTheme: RotatingFormStructureTheme.minimal,
        onFormChanged: (change) {
          stderr.writeln(
            'Switched to "${change.activeName}" '
            '(index ${change.activeIndex}).',
          );
        },
        onSubmit: (value) {
          submission = value;
          shutdownApp();
        },
        entries: [
          RotatingFormEntry(
            name: 'Deploy',
            children: [
              RadioList<String>(
                label: 'service',
                initialValue: 'api',
                options: const [
                  ChoiceOption(value: 'api', label: 'API server'),
                  ChoiceOption(value: 'web', label: 'Web frontend'),
                  ChoiceOption(value: 'worker', label: 'Background worker'),
                ],
              ),
              const SizedBox(height: 1),
              RadioList<String>(
                label: 'environment',
                initialValue: 'staging',
                options: const [
                  ChoiceOption(value: 'staging', label: 'Staging'),
                  ChoiceOption(value: 'production', label: 'Production'),
                ],
              ),
              const SizedBox(height: 1),
              const NumericTextField(
                label: 'replicas',
                initialValue: '2',
                minimum: 1,
                maximum: 10,
                keyboardStepping: true,
              ),
            ],
          ),
          RotatingFormEntry(
            name: 'Incident',
            structureTheme: RotatingFormStructureTheme.cardShell,
            width: RotatingFormWidth.wide,
            theme: TuiThemeData.gruvboxDark,
            submitLabel: 'Page on-call',
            children: [
              RadioList<String>(
                label: 'severity',
                initialValue: 'sev3',
                options: const [
                  ChoiceOption(value: 'sev1', label: 'SEV-1 critical'),
                  ChoiceOption(value: 'sev2', label: 'SEV-2 major'),
                  ChoiceOption(value: 'sev3', label: 'SEV-3 minor'),
                  ChoiceOption(value: 'sev4', label: 'SEV-4 low'),
                ],
              ),
              const SizedBox(height: 1),
              CheckboxGroup<String>(
                label: 'affected',
                initialValues: const ['api'],
                options: const [
                  ChoiceOption(value: 'api', label: 'API server'),
                  ChoiceOption(value: 'web', label: 'Web frontend'),
                  ChoiceOption(value: 'worker', label: 'Background worker'),
                  ChoiceOption(value: 'db', label: 'Database'),
                ],
              ),
              const SizedBox(height: 1),
              const MultilineTextInput(
                label: 'details',
                placeholder: 'What happened?',
                width: 48,
                maxLines: 3,
              ),
            ],
          ),
          RotatingFormEntry(
            name: 'Retro',
            structureTheme: RotatingFormStructureTheme.inverseBands,
            width: RotatingFormWidth.compact,
            theme: TuiThemeData.nord,
            submitLabel: 'File retro',
            children: [
              const DateField(label: 'retro date'),
              const SizedBox(height: 1),
              RadioList<String>(
                label: 'mood',
                initialValue: 'mixed',
                options: const [
                  ChoiceOption(value: 'good', label: 'Went well'),
                  ChoiceOption(value: 'mixed', label: 'Mixed'),
                  ChoiceOption(value: 'rough', label: 'Rough'),
                ],
              ),
              const SizedBox(height: 1),
              const MultilineTextInput(
                label: 'notes',
                placeholder: 'What went well? What hurt?',
                width: 40,
                maxLines: 3,
              ),
            ],
          ),
        ],
      ),
    ),
  );

  final value = submission;
  if (value != null) {
    stdout.writeln(
      'Submitted "${value.formName}" '
      '(index ${value.formIndex}):',
    );
    stdout.writeln(const JsonEncoder.withIndent('  ').convert(value.values));
  }
}
