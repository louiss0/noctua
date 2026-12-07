import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';

import 'submission_session.dart';

/// Minimal end-to-end example of an application-owned submission workflow.
Future<void> main() async {
  await runApp(
    NoctermApp(
      title: 'Vesper',
      theme: TuiThemeData.dark,
      child: SubmissionWorkflow<Map<String, Object?>, String, String>(
        validatingMessage: 'Checking answers...',
        workingMessage: 'Saving profile...',
        validate: (values) {
          final name = ((values['name'] as String?) ?? '').trim();
          if (name.isEmpty) {
            return const ValidationFailure([
              ValidationIssue(label: 'name', message: 'Name is required.'),
            ]);
          }
          return ValidationSuccess(name);
        },
        operation: (name) async {
          await Future<void>.delayed(const Duration(milliseconds: 250));
          return 'Saved profile for $name.';
        },
        successBuilder: (context, message, reset) => ExampleWorkflowSuccess(
          title: message,
          continueLabel: 'Edit another',
          onContinue: reset,
        ),
        builder: (submit, formController, isBusy) => SingleForm(
          controller: formController,
          onSubmit: submit,
          children: const [
            TextInput(label: 'name', placeholder: 'Ada Lovelace'),
            CheckboxField(label: 'subscribe', initialValue: true),
          ],
        ),
      ),
    ),
  );
}
