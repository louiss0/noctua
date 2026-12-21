import 'package:nocterm/nocterm.dart';
import 'package:test/test.dart';
import 'package:noctua/noctua.dart';

import 'test_fields.dart';

void main() {
  test('live review shows JSON answers in submission order and updates as answers change', () async {
    await testNocterm('live form review', (tester) async {
      await tester.pumpComponent(
        SingleForm(
          review: FormReview(),
          onSuccess: (_) => null,
          children: const [
            TestTextField(label: 'name'),
            TestCounterField(label: 'age', initialValue: 18),
          ],
        ),
      );

      expect(tester.terminalState.containsText('"name": ""'), isTrue);
      expect(tester.terminalState.containsText('"age": 18'), isTrue);

      await tester.enterText('Ada');
      expect(tester.terminalState.containsText('"name": "Ada"'), isTrue);

      await tester.sendTab();
      await tester.sendArrowUp();
      expect(tester.terminalState.containsText('"age": 19'), isTrue);
    });
  });

  test('confirm review displays the configured emitted word', () async {
    await testNocterm('confirm review formatting', (tester) async {
      await tester.pumpComponent(
        SingleForm(
          review: const FormReview(),
          onSuccess: (_) => null,
          children: [
            ConfirmField(
              label: 'visibility',
              affirmativeWord: 'public',
              negativeWord: 'private',
              initialValue: 'public',
            ),
          ],
        ),
      );

      expect(tester.findState<ConfirmFieldState>().value, 'public');
      expect(
        tester.terminalState.containsText('"visibility": "public"'),
        isTrue,
      );
    });
  });

  test(
    'paginated review includes values from inactive and unvisited field sets',
    () async {
      await testNocterm('paginated form review', (tester) async {
        final controller = FormController();
        await tester.pumpComponent(
          PaginatedForm(
            review: PaginatedFormReview(),
            controller: controller,
            onSuccess: (_) => null,
            fieldSets: const [
              FieldSet(
                name: 'Identity',
                children: [TestTextField(label: 'name')],
              ),
              FieldSet(
                name: 'Contact',
                children: [TestTextField(label: 'email')],
              ),
            ],
          ),
        );

        await tester.enterText('Ada');
        controller.setActiveFieldSet(2);
        await tester.pump();
        expect(tester.terminalState.containsText('Step 3/3: Review'), isTrue);
        expect(tester.terminalState.containsText('"name": "Ada"'), isTrue);
        expect(tester.terminalState.containsText('"email": ""'), isTrue);
      });
    },
  );

  test('sensitive values are masked while submission remains real', () async {
    await testNocterm('sensitive form review', (tester) async {
      Map<String, Object?>? submitted;
      await tester.pumpComponent(
        SingleForm(
          review: FormReview(),
          onSuccess: (values) {
            submitted = values;
            return null;
          },
          children: const [PasswordInput(label: 'password')],
        ),
      );

      await tester.enterText('secret');
      expect(
        tester.terminalState.containsText('"password": "••••••••"'),
        isTrue,
      );
      expect(tester.terminalState.containsText('secret'), isFalse);

      await tester.sendTab();
      await tester.sendEnter();
      expect(submitted?['password'], 'secret');
    });
  });

  test(
    'fixed review does not change when the live form later changes',
    () async {
      await testNocterm('fixed form review', (tester) async {
        await tester.pumpComponent(
          Column(
            children: [
              SingleForm(
                onSuccess: (_) => null,
                children: const [TestTextField(label: 'name')],
              ),
              FormReview.fixed(values: {'name': 'Captured'}),
            ],
          ),
        );

        expect(tester.terminalState.containsText('"name": "Captured"'), isTrue);
        await tester.enterText('Ada');
        expect(tester.terminalState.containsText('"name": "Captured"'), isTrue);
        expect(tester.terminalState.containsText('"name": "Ada"'), isFalse);
      });
    },
  );

  test(
    'rotating review is scoped to the active field set and identifies it',
    () async {
      await testNocterm('rotating form review', (tester) async {
        await tester.pumpComponent(
          RotatingForm(
            review: FormReview(),
            onSuccess: (_) => null,
            fieldSets: const [
              FieldSet(
                name: 'First',
                children: [TestTextField(label: 'first name')],
              ),
              FieldSet(
                name: 'Second',
                children: [TestTextField(label: 'second name')],
              ),
            ],
          ),
        );

        expect(tester.terminalState.containsText('Review (First)'), isTrue);
        expect(tester.terminalState.containsText('"first name": ""'), isTrue);

        await tester.enterText('Ada');
        expect(
          tester.terminalState.containsText('"first name": "Ada"'),
          isTrue,
        );
      });
    },
  );

  test('field set editing groups rows by field set and Edit jumps back '
      'to that set', () async {
    await testNocterm('editable field set review', (tester) async {
      final controller = FormController();
      await tester.pumpComponent(
        PaginatedForm(
          review: const PaginatedFormReview(
            presentation: PaginatedFormReviewPresentation.editable,
          ),
          controller: controller,
          onSuccess: (_) => null,
          fieldSets: const [
            FieldSet(
              name: 'Identity',
              children: [TestTextField(label: 'name')],
            ),
            FieldSet(
              name: 'Contact',
              children: [TestTextField(label: 'email')],
            ),
          ],
        ),
      );

      await tester.enterText('Ada');
      // Next -> Contact, then Tab past Back to Next -> Review.
      await tester.sendTab();
      await tester.sendEnter();
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendEnter();
      expect(tester.terminalState.containsText('Step 3/3: Review'), isTrue);
      expect(tester.terminalState.containsText('name'), isTrue);
      expect(tester.terminalState.containsText('email'), isTrue);
      // Each earlier field set appears as an editable group.
      expect(tester.terminalState.containsText('Identity'), isTrue);
      expect(tester.terminalState.containsText('Contact'), isTrue);
      expect(tester.terminalState.containsText('[ Edit ]'), isTrue);

      // Initial focus is the first row; Tab reaches the first Edit action.
      await tester.sendTab();
      await tester.sendEnter();
      expect(controller.activeFieldSetIndex, 0);
      expect(tester.terminalState.containsText('Step 1/3: Identity'), isTrue);

      // Next still walks forward through the sets back to the review.
      await tester.sendTab();
      await tester.sendEnter();
      expect(tester.terminalState.containsText('Step 2/3: Contact'), isTrue);
    });
  });

  test('a review hosting the submit action emits the submission map from '
      'inside the review body', () async {
    await testNocterm('review-hosted submit', (tester) async {
      Map<String, Object?>? submitted;
      await tester.pumpComponent(
        PaginatedForm(
          review: const PaginatedFormReview(
            presentation: PaginatedFormReviewPresentation.editable,
            submitLabel: 'Finish',
          ),
          onSuccess: (values) {
            submitted = values;
            return null;
          },
          fieldSets: const [
            FieldSet(
              name: 'Identity',
              children: [TestTextField(label: 'name')],
            ),
          ],
        ),
      );

      await tester.enterText('Ada');
      await tester.sendTab();
      await tester.sendEnter();
      expect(tester.terminalState.containsText('Step 2/2: Review'), isTrue);
      expect(tester.terminalState.containsText('Finish'), isTrue);

      // Tab past the Identity row and Edit action to reach the
      // review's own submit action.
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendEnter();
      expect(submitted, {'name': 'Ada'});
    });
  });
}
