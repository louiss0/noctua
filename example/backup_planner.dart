import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:noctua/themes.dart';

import 'submission_session.dart';

/// A PaginatedForm backup planner: Sources → Schedule → Notifications →
/// Review. It exercises the file picker fields, time field, retention
/// control, and a live review step that owns the submit action.
Future<void> main() async {
  await runApp(
    const NoctermApp(
      title: 'Backup planner example',
      theme: rosePine,
      child: _Example(),
    ),
  );
}

class _Example extends StatelessComponent {
  const _Example();

  @override
  Component build(BuildContext context) {
    return SubmissionSession<Map<String, Object?>>(
      titleFor: (_) => 'Backup plan saved',
      valuesFor: (values) => values,
      builder: (submit) => PaginatedForm(
        structureTheme: PaginatedFormStructureTheme.summaryAside,
        width: PaginatedFormWidth.full,
        backLabel: '< Back',
        nextLabel: 'Next >',
        submitLabel: 'Save backup plan',
        validate: (values) {
          final sources = values['sources to back up'];
          if (sources is! List || sources.isEmpty) {
            return const ValidationFailure([
              ValidationIssue(
                label: 'sources to back up',
                message: 'Select at least one source directory.',
              ),
            ]);
          }
          return const ValidationSuccess();
        },
        onSuccess: submit,
        fieldSets: [
          const FieldSet(
            name: 'Sources',
            children: [
              MultiFilePickerField(
                label: 'sources to back up',
                selectionKind: FileSelectionKind.directory,
                startDirectory: '.',
                width: 60,
              ),
              TextInput(
                label: 'exclude patterns',
                placeholder: '*.tmp, node_modules',
                width: 44,
              ),
            ],
          ),
          FieldSet(
            name: 'Schedule',
            children: [
              Select<String>(
                label: 'frequency',
                initialValue: 'daily',
                options: [
                  ChoiceOption(value: 'hourly', label: 'Hourly'),
                  ChoiceOption(value: 'daily', label: 'Daily'),
                  ChoiceOption(value: 'weekly', label: 'Weekly'),
                  ChoiceOption(value: 'monthly', label: 'Monthly'),
                ],
              ),
              TimeField(label: 'start time', initialValue: Time(2, 30)),
              IntegerField(
                label: 'retention days',
                initialValue: 30,
                minimum: 1,
                maximum: 365,
                step: 7,
              ),
              SwitchField(label: 'encrypted', initialValue: true),
            ],
          ),
          FieldSet(
            name: 'Notifications',
            children: [
              MultiSelect<String>(
                label: 'channels',
                initialValues: ['email'],
                options: [
                  ChoiceOption(value: 'email', label: 'Email'),
                  ChoiceOption(value: 'slack', label: 'Slack'),
                  ChoiceOption(value: 'push', label: 'Push'),
                  ChoiceOption(value: 'none', label: 'No alerts'),
                ],
              ),
              SwitchField(label: 'weekly summary', initialValue: true),
              ConfirmField(label: 'alert on failure'),
            ],
          ),
          FieldSet(
            name: 'Review',
            ownsSubmitAction: true,
            children: const [
              FormReview(
                fieldSetEditing: true,
                submitLabel: 'Save backup plan',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
