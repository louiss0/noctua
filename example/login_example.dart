import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';

import 'submission_session.dart';

/// A compact SingleForm login in a modal frame.
Future<void> main() async {
  await runApp(
    const NoctermApp(
      title: 'Login example',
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
      titleFor: (_) => 'Login submitted',
      valuesFor: (values) => values,
      builder: (submit) => SingleForm(
        title: 'Login',
        submitLabel: 'Sign in',
        structureTheme: SingleFormStructureTheme.modalFrame,
        width: SingleFormWidth.compact,
        onSubmit: submit,
        children: const [
          EmailInput(label: 'email', placeholder: 'ada@example.com', width: 32),
          PasswordInput(label: 'password'),
          CheckboxField(label: 'remember me'),
        ],
      ),
    );
  }
}
