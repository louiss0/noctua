import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';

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
        successBuilder: (context, message, reset) {
          final theme = TuiTheme.of(context);
          return Container(
            decoration: BoxDecoration(color: theme.background),
            padding: const EdgeInsets.all(1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: TextStyle(
                    color: theme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 1),
                FormAction(
                  label: 'Edit another',
                  primary: true,
                  surface: FormActionSurface.canvas,
                  onActivated: reset,
                ),
              ],
            ),
          );
        },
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
