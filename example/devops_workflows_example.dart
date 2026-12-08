import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';

import 'submission_session.dart';

/// A RotatingForm of unrelated DevOps mini-workflows — Deploy, Incident,
/// Retro — sharing one shell. Switching discards the outgoing set's state.
Future<void> main() async {
  await runApp(
    const NoctermApp(
      title: 'DevOps workflows example',
      theme: TuiThemeData.dark,
      child: _Example(),
    ),
  );
}

class _Example extends StatelessComponent {
  const _Example();

  @override
  Component build(BuildContext context) {
    return SubmissionSession<RotatingFormSubmission>(
      titleFor: (submission) => 'DevOps: ${submission.formName} submitted',
      valuesFor: (submission) => submission.values,
      builder: (submit) => RotatingForm(
        onSubmit: submit,
        structureTheme: RotatingFormStructureTheme.inverseBands,
        fieldSets: [
          FieldSet(
            name: 'Deploy',
            submitLabel: 'Deploy now',
            children: [
              CompactSingleSelect<String>(
                label: 'environment',
                options: const [
                  ChoiceOption(value: 'staging', label: 'Staging'),
                  ChoiceOption(value: 'production', label: 'Production'),
                ],
              ),
              const TextInput(label: 'release tag', width: 24),
              const YesNoField(label: 'run migrations'),
            ],
          ),
          FieldSet(
            name: 'Incident',
            submitLabel: 'Open incident',
            children: [
              RadioList<String>(
                label: 'severity',
                horizontal: true,
                options: const [
                  ChoiceOption(value: 'sev1', label: 'SEV1'),
                  ChoiceOption(value: 'sev2', label: 'SEV2'),
                  ChoiceOption(value: 'sev3', label: 'SEV3'),
                ],
              ),
              const TextInput(label: 'summary', width: 48),
              const MultilineTextInput(
                label: 'impact',
                width: 48,
                maxLines: 3,
              ),
            ],
          ),
          FieldSet(
            name: 'Retro',
            submitLabel: 'Save retro',
            children: [
              IntegerRangeField(
                label: 'how did it go',
                minimum: 1,
                maximum: 5,
              ),
              const MultilineTextInput(label: 'notes', width: 48, maxLines: 4),
            ],
          ),
        ],
      ),
    );
  }
}
