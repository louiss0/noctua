import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';

import 'submission_session.dart';

/// A four-step PaginatedForm checkout: Cart → Shipping → Payment → Review.
/// The review field set renders a live FormReview fed by a shared controller:
/// its answers are grouped per field set with Edit actions that jump back,
/// and the submit button lives inside the review body
/// (`ownsSubmitAction` suppresses the shell's own submit).
Future<void> main() async {
  await runApp(
    const NoctermApp(
      title: 'Checkout example',
      theme: TuiThemeData.dark,
      child: _Example(),
    ),
  );
}

class _Example extends StatefulComponent {
  const _Example();

  @override
  State<_Example> createState() => _ExampleState();
}

class _ExampleState extends State<_Example> {
  final _controller = FormController();

  @override
  Component build(BuildContext context) {
    return SubmissionSession<Map<String, Object?>>(
      titleFor: (_) => 'Order placed',
      valuesFor: (values) => values,
      builder: (submit) => PaginatedForm(
        controller: _controller,
        structureTheme: PaginatedFormStructureTheme.stepperHeader,
        onSubmit: submit,
        fieldSets: [
          FieldSet(
            name: 'Cart',
            children: const [
              IntegerStepperField(
                label: 'quantity',
                minimum: 1,
                maximum: 99,
                initialValue: 1,
              ),
              CheckboxField(label: 'gift wrap'),
            ],
          ),
          FieldSet(
            name: 'Shipping',
            children: [
              const TextInput(label: 'full name', width: 36),
              const TextInput(label: 'street address', width: 42),
              const TextInput(label: 'city', width: 24),
              RadioList<String>(
                label: 'speed',
                options: const [
                  ChoiceOption(value: 'standard', label: 'Standard'),
                  ChoiceOption(value: 'express', label: 'Express'),
                ],
              ),
            ],
          ),
          FieldSet(
            name: 'Payment',
            children: [
              CompactSingleSelect<String>(
                label: 'payment method',
                options: const [
                  ChoiceOption(value: 'card', label: 'Card'),
                  ChoiceOption(value: 'paypal', label: 'PayPal'),
                  ChoiceOption(value: 'invoice', label: 'Invoice'),
                ],
              ),
              const NumericTextField(
                label: 'card last four',
                minimum: 0,
                maximum: 9999,
                width: 8,
              ),
            ],
          ),
          FieldSet(
            name: 'Review',
            ownsSubmitAction: true,
            children: [
              FormReview(
                controller: _controller,
                fieldSetEditing: true,
                submitLabel: 'Place order',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
