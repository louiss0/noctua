import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:noctua/themes.dart';

import 'submission_session.dart';

/// A four-step PaginatedForm hackathon registration: Team → Project →
/// Logistics → Review. Field sets retain state while Back/Next navigate;
/// validation runs only on the final Submit and jumps back to the
/// offending field set when it fails.
Future<void> main() async {
  await runApp(
    const NoctermApp(
      title: 'Hackathon registration example',
      theme: catppuccinMacchiato,
      child: _Example(),
    ),
  );
}

class _Example extends StatelessComponent {
  const _Example();

  @override
  Component build(BuildContext context) {
    return SubmissionSession<Map<String, Object?>>(
      titleFor: (_) => 'Team registered',
      valuesFor: (values) => values,
      builder: (submit) => PaginatedForm(
        structureTheme: PaginatedFormStructureTheme.stepperHeader,
        width: PaginatedFormWidth.wide,
        backLabel: '< Back',
        nextLabel: 'Next >',
        submitLabel: 'Register team',
        validate: (values) {
          final name = ((values['team name'] as String?) ?? '').trim();
          if (name.isEmpty) {
            return const ValidationFailure([
              ValidationIssue(
                label: 'team name',
                message: 'Team name is required.',
              ),
            ]);
          }
          final email = ((values['contact email'] as String?) ?? '').trim();
          if (!email.contains('@')) {
            return const ValidationFailure([
              ValidationIssue(
                label: 'contact email',
                message: 'Enter a valid contact email.',
              ),
            ]);
          }
          return const ValidationSuccess();
        },
        onSuccess: submit,
        fieldSets: [
          const FieldSet(
            name: 'Team',
            children: [
              TextInput(
                label: 'team name',
                placeholder: 'null-terminators',
                width: 32,
              ),
              TextInput(
                label: 'contact email',
                placeholder: 'ada@example.com',
                width: 32,
              ),
              TextInput(label: 'city', placeholder: 'Berlin', width: 24),
            ],
          ),
          FieldSet(
            name: 'Project',
            children: [
              TextInput(
                label: 'project title',
                placeholder: 'TUI debugger',
                width: 40,
              ),
              Select<String>(
                label: 'category',
                options: [
                  ChoiceOption(value: 'ai', label: 'AI / ML'),
                  ChoiceOption(value: 'web', label: 'Web'),
                  ChoiceOption(value: 'hardware', label: 'Hardware'),
                  ChoiceOption(value: 'game', label: 'Game'),
                  ChoiceOption(value: 'opendata', label: 'Open data'),
                ],
              ),
              MultilineTextInput(
                label: 'description',
                placeholder: 'What are you building?',
                width: 48,
                maxLines: 3,
              ),
            ],
          ),
          FieldSet(
            name: 'Logistics',
            children: [
              DateField(label: 'arrival date', initialValue: Date(2027, 3, 12)),
              TimeField(label: 'check-in time', initialValue: Time(9, 0)),
              Select<String>(
                label: 't-shirt',
                initialValue: 'm',
                horizontal: true,
                options: [
                  ChoiceOption(value: 's', label: 'S'),
                  ChoiceOption(value: 'm', label: 'M'),
                  ChoiceOption(value: 'l', label: 'L'),
                  ChoiceOption(value: 'xl', label: 'XL'),
                ],
              ),
              MultiSelect<String>(
                label: 'accommodation',
                options: [
                  ChoiceOption(value: 'hotel', label: 'Hotel'),
                  ChoiceOption(value: 'hostel', label: 'Hostel'),
                  ChoiceOption(value: 'campus', label: 'Campus dorms'),
                  ChoiceOption(value: 'none', label: 'Not needed'),
                ],
              ),
            ],
          ),
          FieldSet(
            name: 'Review',
            ownsSubmitAction: true,
            children: [
              FormReview(fieldSetEditing: true, submitLabel: 'Register team'),
            ],
          ),
        ],
      ),
    );
  }
}
