import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';

import 'submission_session.dart';

/// A SingleForm contact form with a suggested topic and a message body.
Future<void> main() async {
  await runApp(
    const NoctermApp(
      title: 'Contact example',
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
      titleFor: (_) => 'Contact submitted',
      valuesFor: (values) => values,
      builder: (submit) => SingleForm(
        title: 'Contact us',
        submitLabel: 'Send message',
        onSubmit: submit,
        children: const [
          TextInput(label: 'name', width: 32),
          EmailInput(label: 'email', width: 36),
          SuggestedTextInput(
            label: 'topic',
            suggestions: [
              TextSuggestion(label: 'Bug report', value: 'bug'),
              TextSuggestion(label: 'Feature request', value: 'feature'),
              TextSuggestion(label: 'Question', value: 'question'),
            ],
          ),
          MultilineTextInput(label: 'message', width: 48, maxLines: 4),
        ],
      ),
    );
  }
}
