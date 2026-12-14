import 'dart:io';

import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';

import 'submission_session.dart';

/// Runs the same developer-onboarding questionnaire as either a single form
/// or a paginated form.
///
/// ```sh
/// dart run example/questionnaire_example.dart single
/// dart run example/questionnaire_example.dart paginated
/// ```
Future<void> main(List<String> args) async {
  final mode = args.isEmpty ? 'single' : args.first;
  if (mode != 'single' && mode != 'paginated') {
    stderr.writeln(
      'Usage: dart run example/questionnaire_example.dart [single|paginated]',
    );
    exitCode = 64;
    return;
  }

  await runApp(
    NoctermApp(
      title:
          'Developer questionnaire '
          '(${mode == 'single' ? 'single' : 'paginated'})',
      theme: TuiThemeData.dark,
      child: SubmissionSession<Map<String, Object?>>(
        titleFor: (_) => 'Submitted questionnaire values',
        valuesFor: (values) => values,
        builder: (submit) =>
            buildQuestionnaireForm(mode: mode, onSuccess: submit),
      ),
    ),
  );
}

/// Builds the questionnaire in one of the two canonical form presentations.
///
/// The same field lists are used in both modes so the single and paginated
/// demonstrations ask exactly the same questions with exactly the same
/// labels. Decorative copy stays outside the form kit. Single forms scroll
/// their own overflowing bodies; oversized paginated content remains the host
/// layout's responsibility.
Component buildQuestionnaireForm({
  required String mode,
  required SubmissionSuccessHandler<Map<String, Object?>> onSuccess,
}) {
  if (mode == 'paginated') {
    return PaginatedForm(
      onSuccess: onSuccess,
      fieldSets: [
        FieldSet(name: 'Profile', children: profileFields()),
        FieldSet(name: 'Preferences', children: preferencesFields()),
        FieldSet(name: 'Follow-up', children: followUpFields()),
      ],
    );
  }

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Developer onboarding questionnaire'),
      const Text(
        'All answers are emitted as one label-keyed map. '
        'The example application owns validation.',
      ),
      SingleForm(
        onSuccess: onSuccess,
        children: [
          ...profileFields(),
          ...preferencesFields(),
          ...followUpFields(),
        ],
      ),
    ],
  );
}

List<Component> profileFields() {
  return const [
    TextInput(label: 'full name', placeholder: 'Ada Lovelace', width: 42),
    TextInput(label: 'email', placeholder: 'ada@example.com', width: 42),
  ];
}

List<Component> preferencesFields() {
  return [
    Select<String>(
      label: 'primary interest',
      initialValue: 'cli',
      options: const [
        ChoiceOption(value: 'cli', label: 'Command-line tools'),
        ChoiceOption(value: 'ui', label: 'Terminal user interfaces'),
        ChoiceOption(value: 'services', label: 'Backend services'),
      ],
    ),
    MultiSelect<String>(
      label: 'languages',
      initialValues: const ['dart'],
      maxSelections: 3,
      options: const [
        ChoiceOption(value: 'dart', label: 'Dart'),
        ChoiceOption(value: 'rust', label: 'Rust'),
        ChoiceOption(value: 'go', label: 'Go'),
        ChoiceOption(value: 'python', label: 'Python'),
      ],
    ),
  ];
}

List<Component> followUpFields() {
  return [
    ConfirmField(label: 'subscribe to updates'),
    MultilineTextInput(
      label: 'anything else',
      placeholder: 'Notes, constraints, or questions',
      width: 48,
      maxLines: 3,
    ),
  ];
}
