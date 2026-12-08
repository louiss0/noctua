import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';

import 'submission_session.dart';

/// A four-step PaginatedForm event booking: Guests → Dates → Extras →
/// Review. The review field set groups answers per field set with Edit
/// jump-backs and hosts the submit action inside its body.
Future<void> main() async {
  await runApp(
    const NoctermApp(
      title: 'Event booking example',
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
      titleFor: (_) => 'Booking requested',
      valuesFor: (values) => values,
      builder: (submit) => PaginatedForm(
        structureTheme: PaginatedFormStructureTheme.cardShell,
        width: PaginatedFormWidth.wide,
        onSubmit: submit,
        fieldSets: [
          FieldSet(
            name: 'Guests',
            children: const [
              TextInput(label: 'lead guest', width: 36),
              EmailInput(label: 'contact email', width: 36),
              IntegerStepperField(label: 'guests', minimum: 1, maximum: 8),
            ],
          ),
          FieldSet(
            name: 'Dates',
            children: const [
              DateField(label: 'check in'),
              DateField(label: 'check out'),
              TimeField(label: 'arrival time'),
            ],
          ),
          FieldSet(
            name: 'Extras',
            children: [
              CheckboxGroup<String>(
                label: 'add-ons',
                options: const [
                  ChoiceOption(value: 'breakfast', label: 'Breakfast'),
                  ChoiceOption(value: 'parking', label: 'Parking'),
                  ChoiceOption(value: 'late-checkout', label: 'Late checkout'),
                ],
              ),
              const MultilineTextInput(
                label: 'special requests',
                width: 44,
                maxLines: 3,
              ),
            ],
          ),
          FieldSet(
            name: 'Review',
            ownsSubmitAction: true,
            children: const [
              FormReview(
                fieldSetEditing: true,
                submitLabel: 'Request booking',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
