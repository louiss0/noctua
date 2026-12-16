import 'package:nocterm/nocterm.dart';
import 'package:test/test.dart';
import 'package:noctua/noctua.dart';

import 'test_fields.dart';

void main() {
  test(
    'single form renders a form-registered review after its fields',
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
    'paginated form appends a form-registered review as the final step',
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
    'rotating form renders a form-registered review in the active body',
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
    'single and rotating forms let a form-registered review own submit',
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

  test('forms reject reviews hidden inside wrapper components', () async {
    Future<List<Object>> frameErrors(Component component) async {
      final reported = <Object>[];
      final previousHandler = NoctermError.onError;
      NoctermError.onError = (details) => reported.add(details.exception);
      try {
        await testNocterm('wrapped review error', (tester) async {
          await tester.pumpComponent(component);
          await tester.pump();
        });
      } finally {
        NoctermError.onError = previousHandler;
      }
      return reported;
    }

    void expectReviewPlacementError(List<Object> errors) {
      expect(
        errors.whereType<StateError>().any(
          (error) => error.message.contains('cannot be a child of a form'),
        ),
        isTrue,
        reason: 'frame errors: $errors',
      );
    }

    expectReviewPlacementError(
      await frameErrors(
        SingleForm(
          onSuccess: (_) => null,
          children: const [
            TestTextField(label: 'name'),
            Column(children: [FormReview()]),
          ],
        ),
      ),
    );
    expectReviewPlacementError(
      await frameErrors(
        PaginatedForm(
          onSuccess: (_) => null,
          fieldSets: const [
            FieldSet(
              name: 'Identity',
              children: [
                TestTextField(label: 'name'),
                Column(children: [FormReview()]),
              ],
            ),
          ],
        ),
      ),
    );
    expectReviewPlacementError(
      await frameErrors(
        RotatingForm(
          onSuccess: (_) => null,
          fieldSets: const [
            FieldSet(
              name: 'Signup',
              children: [
                TestTextField(label: 'email'),
                Column(children: [FormReview()]),
              ],
            ),
          ],
        ),
      ),
    );
  });

  test(
    'forms reject fixed reviews registered as the live review prop',
    () async {
      Future<Object?> mountError(Component component) async {
        Object? error;
        await testNocterm('fixed review prop error', (tester) async {
          try {
            await tester.pumpComponent(component);
          } catch (e) {
            error = e;
          }
        });
        return error;
      }

      final fixed = FormReview.fixed(values: const {'name': 'Ada'});
      expect(
        await mountError(
          SingleForm(
            review: fixed,
            onSuccess: (_) => null,
            children: const [TestTextField(label: 'name')],
          ),
        ),
        isA<ArgumentError>(),
      );
      expect(
        await mountError(
          PaginatedForm(
            review: fixed,
            onSuccess: (_) => null,
            fieldSets: const [
              FieldSet(
                name: 'Identity',
                children: [TestTextField(label: 'name')],
              ),
            ],
          ),
        ),
        isA<ArgumentError>(),
      );
      expect(
        await mountError(
          RotatingForm(
            review: fixed,
            onSuccess: (_) => null,
            fieldSets: const [
              FieldSet(
                name: 'Signup',
                children: [TestTextField(label: 'email')],
              ),
            ],
          ),
        ),
        isA<ArgumentError>(),
      );
    },
  );
}
