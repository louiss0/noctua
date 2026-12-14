import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

import 'test_fields.dart';

PaginatedForm buildForm(
  SubmissionSuccessHandler<Map<String, Object?>> onSuccess,
) {
  return PaginatedForm(
    onSuccess: onSuccess,
    fieldSets: const [
      FieldSet(
        name: 'Identity',
        children: [
          TestTextField(label: 'name'),
          TestCounterField(label: 'age', initialValue: 18),
        ],
      ),
      FieldSet(
        name: 'Contact',
        children: [TestTextField(label: 'email')],
      ),
    ],
  );
}

Future<void> activateFocusedAction(dynamic tester) async {
  await tester.sendEnter();
}

void main() {
  test(
    'a paginated form retains field state moving backward and forward',
    () async {
      await testNocterm('state retention', (tester) async {
        await tester.pumpComponent(buildForm((_) => null));

        await tester.enterText('Ada');
        // name -> age -> Next.
        await tester.sendTab();
        await tester.sendArrowUp();
        await tester.sendTab();
        await activateFocusedAction(tester);
        expect(tester.terminalState.containsText('Step 2/2: Contact'), isTrue);

        await tester.enterText('ada@example.com');

        // email -> Back; go back to field set one and confirm state survives.
        await tester.sendTab();
        await activateFocusedAction(tester);
        expect(tester.terminalState.containsText('Step 1/2: Identity'), isTrue);
        expect(tester.terminalState.containsText('"Ada"'), isTrue);
        expect(tester.terminalState.containsText('< 19 >'), isTrue);

        // Forward again: the email typed on field set two is still there.
        await tester.sendTab();
        await tester.sendTab();
        await activateFocusedAction(tester);
        expect(tester.terminalState.containsText('Step 2/2: Contact'), isTrue);
        expect(tester.terminalState.containsText('"ada@example.com"'), isTrue);
      });
    },
  );

  test('inactive field sets cannot receive focus', () async {
    await testNocterm('inactive focus', (tester) async {
      await tester.pumpComponent(buildForm((_) => null));

      // Focus starts on the first field of field set one. Tab order on field set one
      // is name -> age -> Next; the email field on the inactive field set is
      // never reachable.
      expect(tester.terminalState.containsText('> name'), isTrue);
      await tester.sendTab();
      expect(tester.terminalState.containsText('> age'), isTrue);
      expect(tester.terminalState.containsText('> email'), isFalse);
      await tester.sendTab();
      // Next action focused; activating it must not happen from typing.
      // Cycle once more: focus wraps back to name, never landing on email.
      await tester.sendTab();
      expect(tester.terminalState.containsText('> name'), isTrue);
      expect(tester.terminalState.containsText('> email'), isFalse);
    });
  });

  test('back is unavailable on the first field set', () async {
    await testNocterm('back availability', (tester) async {
      await tester.pumpComponent(buildForm((_) => null));
      expect(tester.terminalState.containsText('< Back'), isFalse);

      // Move to field set two.
      await tester.sendTab();
      await tester.sendTab();
      await activateFocusedAction(tester);
      expect(tester.terminalState.containsText('< Back'), isTrue);
    });
  });

  test('final field set submission includes values from every field set', () async {
    await testNocterm('full submission', (tester) async {
      Map<String, Object?>? submitted;
      await tester.pumpComponent(
        buildForm((values) {
          submitted = values;
          return null;
        }),
      );

      // Edit only field set one, then move forward and submit on field set two.
      await tester.enterText('Ada');
      await tester.sendTab();
      await tester.sendArrowUp();
      await tester.sendTab();
      await activateFocusedAction(tester);

      // On field set two focus starts on its first field; tab to Submit.
      await tester.sendTab();
      await tester.sendTab();
      await activateFocusedAction(tester);

      expect(submitted, isNotNull);
      expect(submitted, {'name': 'Ada', 'age': 19, 'email': ''});
      expect(submitted!.keys.toList(), ['name', 'age', 'email']);
    });
  });

  test('submission includes values from field sets never visited', () async {
    await testNocterm('unvisited field sets', (tester) async {
      Map<String, Object?>? submitted;
      await tester.pumpComponent(
        PaginatedForm(
          onSuccess: (values) {
            submitted = values;
            return null;
          },
          fieldSets: const [
            FieldSet(
              name: 'Only field set one',
              children: [TestTextField(label: 'first')],
            ),
            FieldSet(
              name: 'Never edited',
              children: [
                TestTextField(label: 'second', initialValue: 'untouched'),
                TestCounterField(label: 'third', initialValue: 7),
              ],
            ),
          ],
        ),
      );

      // Go straight to field set two without editing anything, then submit
      // without touching the field set-two fields.
      await tester.sendTab();
      await activateFocusedAction(tester);
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendTab();
      await activateFocusedAction(tester);

      expect(submitted, {'first': '', 'second': 'untouched', 'third': 7});
    });
  });

  test('field set changes do not emit or transform values', () async {
    await testNocterm('no emission on paging', (tester) async {
      var submissions = 0;
      await tester.pumpComponent(
        buildForm((_) {
          submissions++;
          return null;
        }),
      );

      await tester.enterText('Ada');
      await tester.sendTab();
      await tester.sendTab();
      await activateFocusedAction(tester);
      expect(tester.terminalState.containsText('Step 2/2: Contact'), isTrue);
      expect(submissions, 0);
    });
  });

  test('enter inside a field does not submit or change field sets', () async {
    await testNocterm('enter ownership', (tester) async {
      var submissions = 0;
      await tester.pumpComponent(
        buildForm((_) {
          submissions++;
          return null;
        }),
      );

      // Focus is on the name field. The fixture does not consume Enter, so
      // it bubbles without activating anything: no field set change, no submit.
      await tester.sendEnter();
      expect(tester.terminalState.containsText('Step 1/2: Identity'), isTrue);
      expect(submissions, 0);
    });
  });

  test('field set bodies accept presentation and flex children', () async {
    final reported = <Object>[];
    final previousHandler = NoctermError.onError;
    NoctermError.onError = (details) => reported.add(details.exception);
    try {
      await testNocterm('layout children', size: const Size(80, 24), (
        tester,
      ) async {
        await tester.pumpComponent(
          PaginatedForm(
            onSuccess: (_) => null,
            fieldSets: const [
              FieldSet(
                name: 'Identity',
                children: [
                  FormNote('a helpful note'),
                  TestTextField(label: 'name'),
                  Spacer(),
                  TestTextField(label: 'other'),
                ],
              ),
              FieldSet(
                name: 'Contact',
                children: [TestTextField(label: 'email')],
              ),
            ],
          ),
        );
        await tester.pump();

        expect(tester.terminalState.containsText('a helpful note'), isTrue);
        expect(tester.terminalState.containsText('> name'), isTrue);
        expect(tester.terminalState.containsText('other'), isTrue);
      });
    } finally {
      NoctermError.onError = previousHandler;
    }
    expect(reported.isEmpty, isTrue, reason: 'frame errors: $reported');
  });
}
