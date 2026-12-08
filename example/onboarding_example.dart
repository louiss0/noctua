import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';

import 'submission_session.dart';

/// A four-step PaginatedForm onboarding wizard:
/// Welcome → Workspace → Consent → Review. The review field set groups
/// answers per field set with Edit jump-backs and hosts the submit
/// action inside its body.
Future<void> main() async {
  await runApp(
    const NoctermApp(
      title: 'Onboarding example',
      theme: TuiThemeData.dark,
      child: _Example(),
    ),
  );
}

class _Example extends StatelessComponent {
  const _Example();

  @override
  Component build(BuildContext context) {
    return SubmissionSession<Map<String, Object?>>(
      titleFor: (_) => 'Onboarding complete',
      valuesFor: (values) => values,
      builder: (submit) => PaginatedForm(
        structureTheme: PaginatedFormStructureTheme.modalFrame,
        onSubmit: submit,
        fieldSets: [
          FieldSet(
            name: 'Welcome',
            children: [
              const FormNote('A few questions to set up your workspace.'),
              const TextInput(label: 'display name', width: 32),
            ],
          ),
          FieldSet(
            name: 'Workspace',
            children: [
              const TextInput(label: 'team name', width: 32),
              CompactSingleSelect<String>(
                label: 'team size',
                options: const [
                  ChoiceOption(value: '1-5', label: '1–5'),
                  ChoiceOption(value: '6-20', label: '6–20'),
                  ChoiceOption(value: '21+', label: '21+'),
                ],
              ),
            ],
          ),
          FieldSet(
            name: 'Consent',
            children: const [
              CheckboxField(label: 'accept terms of service'),
              YesNoField(label: 'share anonymous usage data'),
            ],
          ),
          FieldSet(
            name: 'Review',
            ownsSubmitAction: true,
            children: const [
              FormReview(fieldSetEditing: true, submitLabel: 'Finish setup'),
            ],
          ),
        ],
      ),
    );
  }
}
