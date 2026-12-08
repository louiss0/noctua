import 'package:test/test.dart';
import 'package:vesper/vesper.dart';
import 'package:nocterm/nocterm.dart';

import 'test_fields.dart';

void main() {
  test(
    'submit action inside a single form body emits the submission map',
    () async {
      await testNocterm('body submit action', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            onSubmit: (values) => submitted = values,
            children: const [
              TestTextField(label: 'name'),
              FormSubmitAction(label: 'Send'),
            ],
          ),
        );

        await tester.enterText('Ada');
        await tester.sendTab();
        await tester.sendEnter();
        expect(submitted, {'name': 'Ada'});
      });
    },
  );
  test(
    'a field set owning its submit action suppresses the shell submit '
    'while Back stays available',
    () async {
      await testNocterm('body-owned submit', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          PaginatedForm(
            onSubmit: (values) => submitted = values,
            fieldSets: const [
              FieldSet(
                name: 'Identity',
                children: [TestTextField(label: 'name')],
              ),
              FieldSet(
                name: 'Review',
                ownsSubmitAction: true,
                children: [FormSubmitAction(label: 'Place order')],
              ),
            ],
          ),
        );

        await tester.enterText('Ada');
        await tester.sendTab();
        await tester.sendEnter();
        expect(tester.terminalState.containsText('Step 2/2: Review'), isTrue);
        // The shell no longer renders its own submit; only the body's
        // submit action exists.
        expect(tester.terminalState.containsText('Submit'), isFalse);
        expect(
          tester.terminalState.containsText('Place order'),
          isTrue,
        );
        expect(tester.terminalState.containsText('< Back'), isTrue);

        // Activate the body's submit action — it is the first focusable
        // participant on the review field set.
        await tester.sendEnter();
        expect(submitted, {'name': 'Ada'});
      });
    },
  );
}

