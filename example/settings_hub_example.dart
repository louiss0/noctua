import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';

import 'submission_session.dart';

/// A RotatingForm settings hub: Profile, Notifications, Security.
/// Each field set carries its own ambient theme and structural theme, so
/// switching visibly restyles the active body.
Future<void> main() async {
  await runApp(
    const NoctermApp(
      title: 'Settings hub example',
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
      titleFor: (submission) =>
          'Settings hub: ${submission.formName} submitted',
      valuesFor: (submission) => submission.values,
      builder: (submit) => RotatingForm(
        onSubmit: submit,
        structureTheme: RotatingFormStructureTheme.cardShell,
        submitLabel: 'Save',
        fieldSets: const [
          FieldSet(
            name: 'Profile',
            theme: TuiThemeData.nord,
            children: [
              TextInput(label: 'display name', width: 32),
              EmailInput(label: 'email', width: 36),
              MultilineTextInput(label: 'bio', width: 44, maxLines: 3),
            ],
          ),
          FieldSet(
            name: 'Notifications',
            theme: TuiThemeData.gruvboxDark,
            submitLabel: 'Save preferences',
            children: [
              SwitchField(label: 'email notifications', initialValue: true),
              SwitchField(label: 'push notifications'),
            ],
          ),
          FieldSet(
            name: 'Security',
            theme: TuiThemeData.dracula,
            structureTheme: RotatingFormStructureTheme.modalFrame,
            children: [
              PasswordInput(label: 'current password'),
              PasswordInput(label: 'new password'),
              SwitchField(label: 'two-factor authentication'),
            ],
          ),
        ],
      ),
    );
  }
}
