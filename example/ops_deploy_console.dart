import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:noctua/themes.dart';

import 'submission_session.dart';

/// A RotatingForm ops console with three independent workflows — Build,
/// Deploy, Rollback — sharing one shell. Each field set overrides its own
/// ambient theme, structural theme, and Submit label; switching discards
/// the outgoing set's state, so each workflow starts fresh.
Future<void> main() async {
  await runApp(
    const NoctermApp(
      title: 'Ops deploy console example',
      theme: kanagawaWave,
      child: _Example(),
    ),
  );
}

class _Example extends StatelessComponent {
  const _Example();

  @override
  Component build(BuildContext context) {
    return SubmissionSession<RotatingFormSubmission>(
      titleFor: (submission) => 'Ops console: ${submission.formName} submitted',
      valuesFor: (submission) => submission.values,
      builder: (submit) => RotatingForm(
        onSuccess: submit,
        submitLabel: 'Run',
        structureTheme: RotatingFormStructureTheme.cardShell,
        width: RotatingFormWidth.wide,
        fieldSets: [
          FieldSet(
            name: 'Build',
            theme: tokyoNight,
            submitLabel: 'Build image',
            structureTheme: RotatingFormStructureTheme.modalFrame,
            children: [
              TextInput(label: 'release tag', placeholder: 'v1.4.2', width: 24),
              Select<String>(
                label: 'branch',
                initialValue: 'main',
                options: [
                  ChoiceOption(value: 'main', label: 'main'),
                  ChoiceOption(value: 'develop', label: 'develop'),
                  ChoiceOption(value: 'feature', label: 'feature/*'),
                ],
              ),
              IntegerField(
                label: 'build number',
                initialValue: 1,
                minimum: 1,
                maximum: 9999,
              ),
              SwitchField(label: 'sign artifacts', initialValue: true),
            ],
          ),
          FieldSet(
            name: 'Deploy',
            theme: gruvboxMaterialDark,
            submitLabel: 'Deploy now',
            structureTheme: RotatingFormStructureTheme.inverseBands,
            children: [
              Select<String>(
                label: 'environment',
                options: [
                  ChoiceOption(value: 'staging', label: 'Staging'),
                  ChoiceOption(value: 'production', label: 'Production'),
                ],
              ),
              Select<String>(
                label: 'region',
                horizontal: true,
                options: [
                  ChoiceOption(value: 'us-east-1', label: 'us-east-1'),
                  ChoiceOption(value: 'eu-west-1', label: 'eu-west-1'),
                  ChoiceOption(value: 'ap-south-1', label: 'ap-south-1'),
                ],
              ),
              IntegerField(
                label: 'instances',
                initialValue: 2,
                minimum: 1,
                maximum: 64,
                step: 2,
              ),
              SwitchField(label: 'canary rollout'),
              ConfirmField(label: 'require approval'),
            ],
          ),
          FieldSet(
            name: 'Rollback',
            theme: poimandres,
            submitLabel: 'Rollback release',
            children: [
              Select<String>(
                label: 'release to roll back',
                options: [
                  ChoiceOption(value: 'v1.4.1', label: 'v1.4.1'),
                  ChoiceOption(value: 'v1.4.0', label: 'v1.4.0'),
                  ChoiceOption(value: 'v1.3.9', label: 'v1.3.9'),
                ],
              ),
              MultilineTextInput(
                label: 'reason',
                placeholder: 'What went wrong?',
                width: 44,
                maxLines: 3,
              ),
              ConfirmField(
                label: 'roll back now',
                affirmativeWord: 'Rollback',
                negativeWord: 'Cancel',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
