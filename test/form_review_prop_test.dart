import 'package:nocterm/nocterm.dart';
import 'package:test/test.dart';
import 'package:noctua/noctua.dart';

import 'test_fields.dart';

void main() {
  test(
    'single form renders a prop-registered review after its fields',
    () async {
      await testNocterm('single review prop', (tester) async {
        await tester.pumpComponent(
          SingleForm(
            review: const FormReview(),
            onSuccess: (_) => null,
            children: const [TestTextField(label: 'name')],
          ),
        );

        expect(
          tester.terminalState.containsText('name: (empty string)'),
          isTrue,
        );
      });
    },
  );

  test(
    'paginated form appends a prop-registered review as the final step',
    () async {
      await testNocterm('paginated review prop', (tester) async {
        await tester.pumpComponent(
          PaginatedForm(
            review: const FormReview(),
            onSuccess: (_) => null,
            fieldSets: const [
              FieldSet(
                name: 'Identity',
                children: [TestTextField(label: 'name')],
              ),
            ],
          ),
        );

        expect(tester.terminalState.containsText('Step 1/2: Identity'), isTrue);
        await tester.enterText('Ada');
        await tester.sendTab();
        await tester.sendEnter();
        expect(tester.terminalState.containsText('Step 2/2: Review'), isTrue);
        expect(tester.terminalState.containsText('name: Ada'), isTrue);
      });
    },
  );

  test(
    'rotating form renders a prop-registered review in the active body',
    () async {
      await testNocterm('rotating review prop', (tester) async {
        await tester.pumpComponent(
          RotatingForm(
            review: const FormReview(),
            onSuccess: (_) => null,
            fieldSets: const [
              FieldSet(
                name: 'Signup',
                children: [TestTextField(label: 'email')],
              ),
            ],
          ),
        );

        expect(
          tester.terminalState.containsText('email: (empty string)'),
          isTrue,
        );
      });
    },
  );

  test(
    'single and rotating forms let a prop-registered review own submit',
    () async {
      await testNocterm('review owned submit', (tester) async {
        await tester.pumpComponent(
          Column(
            children: [
              SingleForm(
                review: const FormReview(submitLabel: 'Finish single'),
                onSuccess: (_) => null,
                children: const [TestTextField(label: 'single field')],
              ),
              RotatingForm(
                review: const FormReview(submitLabel: 'Finish rotating'),
                onSuccess: (_) => null,
                fieldSets: const [
                  FieldSet(
                    name: 'Signup',
                    children: [TestTextField(label: 'rotating field')],
                  ),
                ],
              ),
            ],
          ),
        );

        final state = tester.terminalState;
        expect(state.containsText('[ Finish single ]'), isTrue);
        expect(state.containsText('[ Finish rotating ]'), isTrue);
        expect(state.containsText('[ Submit ]'), isFalse);
      });
    },
  );

  test('forms reject reviews nested in user-supplied children', () async {
    Future<Object?> mountError(Component component) async {
      Object? error;
      await testNocterm('nested review error', (tester) async {
        try {
          await tester.pumpComponent(component);
        } catch (e) {
          error = e;
        }
      });
      return error;
    }

    expect(
      await mountError(
        SingleForm(
          onSuccess: (_) => null,
          children: const [
            TestTextField(label: 'name'),
            FormReview(),
          ],
        ),
      ),
      isA<ArgumentError>(),
    );
    expect(
      await mountError(
        PaginatedForm(
          onSuccess: (_) => null,
          fieldSets: const [
            FieldSet(
              name: 'Identity',
              children: [
                TestTextField(label: 'name'),
                FormReview(),
              ],
            ),
          ],
        ),
      ),
      isA<ArgumentError>(),
    );
    expect(
      await mountError(
        RotatingForm(
          onSuccess: (_) => null,
          fieldSets: const [
            FieldSet(
              name: 'Signup',
              children: [
                TestTextField(label: 'email'),
                FormReview(),
              ],
            ),
          ],
        ),
      ),
      isA<ArgumentError>(),
    );
  });
}
