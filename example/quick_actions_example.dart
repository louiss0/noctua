import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';

import 'submission_session.dart';

/// The smallest useful RotatingForm: two field sets — New ticket and
/// Lookup — with the plain structural theme and no overrides.
Future<void> main() async {
  await runApp(
    const NoctermApp(
      title: 'Quick actions example',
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
      titleFor: (submission) => 'Quick actions: ${submission.formName} submitted',
      valuesFor: (submission) => submission.values,
      builder: (submit) => RotatingForm(
        onSubmit: submit,
        fieldSets: const [
          FieldSet(
            name: 'New ticket',
            children: [
              TextInput(label: 'title', width: 40),
              MultilineTextInput(
                label: 'description',
                width: 48,
                maxLines: 3,
              ),
            ],
          ),
          FieldSet(
            name: 'Lookup',
            children: [
              SearchInput(label: 'ticket id or keyword', width: 40),
            ],
          ),
        ],
      ),
    );
  }
}
