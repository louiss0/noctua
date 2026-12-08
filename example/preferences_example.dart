import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';

import 'submission_session.dart';

/// A SingleForm preferences panel mixing radio, switch, and select fields.
Future<void> main() async {
  await runApp(
    const NoctermApp(
      title: 'Preferences example',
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
      titleFor: (_) => 'Preferences submitted',
      valuesFor: (values) => values,
      builder: (submit) => SingleForm(
        title: 'Preferences',
        submitLabel: 'Save',
        structureTheme: SingleFormStructureTheme.inverseBands,
        onSubmit: submit,
        children: [
          RadioList<String>(
            label: 'theme',
            horizontal: true,
            options: const [
              ChoiceOption(value: 'light', label: 'Light'),
              ChoiceOption(value: 'dark', label: 'Dark'),
              ChoiceOption(value: 'system', label: 'System'),
            ],
          ),
          const SwitchField(label: 'notifications', initialValue: true),
          CompactSingleSelect<String>(
            label: 'digest frequency',
            options: const [
              ChoiceOption(value: 'daily', label: 'Daily'),
              ChoiceOption(value: 'weekly', label: 'Weekly'),
              ChoiceOption(value: 'never', label: 'Never'),
            ],
          ),
        ],
      ),
    );
  }
}
