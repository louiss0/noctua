import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';

/// Minimal end-to-end example of a form-owned submission pipeline.
///
/// Validation and the success operation are application-owned callbacks;
/// the form captures the fixed submission, shows progress and validation
/// feedback, offers retry after operational failures, and displays the
/// returned success message while remaining editable.
Future<void> main() async {
  await runApp(
    NoctermApp(
      title: 'Noctua',
      theme: TuiThemeData.dark,
      child: SingleForm(
        validatingMessage: 'Checking answers...',
        processingMessage: 'Saving profile...',
        validate: (values) {
          final name = ((values['name'] as String?) ?? '').trim();
          if (name.isEmpty) {
            return const ValidationFailure([
              ValidationIssue(label: 'name', message: 'Name is required.'),
            ]);
          }
          return const ValidationSuccess();
        },
        onSuccess: (values) async {
          await Future<void>.delayed(const Duration(milliseconds: 250));
          return 'Saved profile for ${(values['name'] as String).trim()}.';
        },
        children: const [
          TextInput(label: 'name', placeholder: 'Ada Lovelace'),
          CheckboxField(label: 'subscribe', initialValue: true),
        ],
      ),
    ),
  );
}
