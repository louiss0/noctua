import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';

import 'submission_session.dart';

/// A wide SingleForm account registration in a card shell.
Future<void> main() async {
  await runApp(
    const NoctermApp(
      title: 'Sign up example',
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
      titleFor: (_) => 'Sign up submitted',
      valuesFor: (values) => values,
      builder: (submit) => SingleForm(
        title: 'Create account',
        submitLabel: 'Create account',
        structureTheme: SingleFormStructureTheme.cardShell,
        width: SingleFormWidth.wide,
        onSubmit: submit,
        children: const [
          TextInput(label: 'username', placeholder: 'ada_lovelace', width: 32),
          EmailInput(label: 'email', width: 36),
          TelephoneInput(label: 'phone', width: 32),
          PasswordInput(label: 'password'),
          CheckboxField(label: 'accept terms'),
        ],
      ),
    );
  }
}
