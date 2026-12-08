import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';

import 'submission_session.dart';

/// A three-step PaginatedForm survey: Satisfaction → Details → Review.
/// The review field set groups answers per field set with Edit
/// jump-backs and hosts the submit action inside its body.
Future<void> main() async {
  await runApp(
    const NoctermApp(
      title: 'Survey example',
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
      titleFor: (_) => 'Survey submitted',
      valuesFor: (values) => values,
      builder: (submit) => PaginatedForm(
        structureTheme: PaginatedFormStructureTheme.summaryAside,
        onSubmit: submit,
        fieldSets: [
          FieldSet(
            name: 'Satisfaction',
            children: [
              RadioList<String>(
                label: 'overall satisfaction',
                horizontal: true,
                options: const [
                  ChoiceOption(value: '1', label: '1'),
                  ChoiceOption(value: '2', label: '2'),
                  ChoiceOption(value: '3', label: '3'),
                  ChoiceOption(value: '4', label: '4'),
                  ChoiceOption(value: '5', label: '5'),
                ],
              ),
              IntegerRangeField(
                label: 'likelihood to recommend',
                minimum: 0,
                maximum: 10,
              ),
            ],
          ),
          FieldSet(
            name: 'Details',
            children: [
              CheckboxGroup<String>(
                label: 'what should improve',
                options: const [
                  ChoiceOption(value: 'speed', label: 'Faster load times'),
                  ChoiceOption(value: 'docs', label: 'Better documentation'),
                  ChoiceOption(value: 'ui', label: 'Nicer interface'),
                ],
              ),
              const MultilineTextInput(
                label: 'anything else',
                width: 44,
                maxLines: 3,
              ),
            ],
          ),
          FieldSet(
            name: 'Review',
            ownsSubmitAction: true,
            children: const [
              FormReview(fieldSetEditing: true, submitLabel: 'Submit survey'),
            ],
          ),
        ],
      ),
    );
  }
}
