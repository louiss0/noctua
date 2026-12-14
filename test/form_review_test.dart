import 'package:nocterm/nocterm.dart';
import 'package:test/test.dart';
import 'package:noctua/noctua.dart';

import 'test_fields.dart';

void main() {
  test('live review shows labels in submission order and updates as answers change', () async {
    await testNocterm('live form review', (tester) async {
      await tester.pumpComponent(
        SingleForm(
          onSuccess: (_) => null,
          children: const [
            TestTextField(label: 'name'),
            TestCounterField(label: 'age', initialValue: 18),
            FormReview(),
          ],
        ),
      );

      expect(tester.terminalState.containsText('name: (empty string)'), isTrue);
      expect(tester.terminalState.containsText('age: 18'), isTrue);

      await tester.enterText('Ada');
      expect(tester.terminalState.containsText('name: Ada'), isTrue);

      await tester.sendTab();
      await tester.sendArrowUp();
      expect(tester.terminalState.containsText('age: 19'), isTrue);
    });
  });

  test('confirm review displays the configured emitted word', () async {
    await testNocterm('confirm review formatting', (tester) async {
      await tester.pumpComponent(
        SingleForm(
          onSuccess: (_) => null,
          children: [
            ConfirmField(
              label: 'visibility',
              affirmativeWord: 'public',
              negativeWord: 'private',
              initialValue: 'public',
            ),
            const FormReview(),
          ],
        ),
      );

      expect(tester.findState<ConfirmFieldState>().value, 'public');
      expect(tester.terminalState.containsText('visibility: public'), isTrue);
    });
  });

  test(
    'paginated review includes values from inactive and unvisited field sets',
    () async {
      await testNocterm('paginated form review', (tester) async {
        final controller = FormController();
        await tester.pumpComponent(
          PaginatedForm(
            controller: controller,
            onSuccess: (_) => null,
            fieldSets: const [
              FieldSet(
                name: 'Identity',
                children: [TestTextField(label: 'name')],
              ),
              FieldSet(
                name: 'Review',
                children: [
                  TestTextField(label: 'email'),
                  FormReview(),
                ],
              ),
            ],
          ),
        );

        await tester.enterText('Ada');
        await tester.sendTab();
        await tester.sendEnter();
        expect(tester.terminalState.containsText('Step 2/2: Review'), isTrue);
        expect(tester.terminalState.containsText('name: Ada'), isTrue);
        expect(
          tester.terminalState.containsText('email: (empty string)'),
          isTrue,
        );
      });
    },
  );

  test('sensitive values are masked while submission remains real', () async {
    await testNocterm('sensitive form review', (tester) async {
      Map<String, Object?>? submitted;
      await tester.pumpComponent(
        SingleForm(
          onSuccess: (values) {
            submitted = values;
            return null;
          },
          children: const [
            PasswordInput(label: 'password'),
            FormReview(),
          ],
        ),
      );

      await tester.enterText('secret');
      expect(tester.terminalState.containsText('password: ••••••••'), isTrue);
      expect(tester.terminalState.containsText('password: secret'), isFalse);

      await tester.sendTab();
      await tester.sendEnter();
      expect(submitted?['password'], 'secret');
    });
  });

  test(
    'fixed review defines display for representative typed values',
    () async {
      await testNocterm('typed review display', (tester) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: [
              const TestTextField(label: 'host'),
              FormReview.fixed(
                values: {
                  'missing': null,
                  'empty text': '',
                  'flag': false,
                  'count': 0,
                  'empty list': const <String>[],
                  'multiline': 'first\nsecond',
                  'path': const FilePathValue('build/out.txt'),
                  'color': const RgbColor(102, 51, 153),
                  'timestamp': DateTime.utc(2026, 3, 4, 5, 6, 7),
                  'object': const _ReviewObject(),
                },
              ),
            ],
          ),
        );

        final state = tester.terminalState;
        expect(state.containsText('missing: (empty)'), isTrue);
        expect(state.containsText('empty text: (empty string)'), isTrue);
        expect(state.containsText('flag: false'), isTrue);
        expect(state.containsText('count: 0'), isTrue);
        expect(state.containsText('empty list: (empty collection)'), isTrue);
        expect(state.containsText('multiline: first / second'), isTrue);
        expect(state.containsText('path: build/out.txt'), isTrue);
        expect(state.containsText('color: #663399'), isTrue);
        expect(
          state.containsText('timestamp: 2026-03-04 05:06:07.000Z'),
          isTrue,
        );
        expect(state.containsText('object: review-object'), isTrue);
      });
    },
  );

  test(
    'sensitive empty collections retain their empty-state meaning',
    () async {
      await testNocterm('sensitive collection review', (tester) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: [
              const TestTextField(label: 'host'),
              FormReview.fixed(
                sensitiveLabels: const {'empty secret', 'secret'},
                values: const {
                  'empty secret': <String>[],
                  'secret': ['token'],
                },
              ),
            ],
          ),
        );

        expect(
          tester.terminalState.containsText('empty secret: (empty collection)'),
          isTrue,
        );
        expect(tester.terminalState.containsText('secret: ••••••••'), isTrue);
      });
    },
  );

  test(
    'fixed review does not change when the live form later changes',
    () async {
      await testNocterm('fixed form review', (tester) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: [
              const TestTextField(label: 'name'),
              FormReview.fixed(values: {'name': 'Captured'}),
            ],
          ),
        );

        expect(tester.terminalState.containsText('name: Captured'), isTrue);
        await tester.enterText('Ada');
        expect(tester.terminalState.containsText('name: Captured'), isTrue);
        expect(tester.terminalState.containsText('name: Ada'), isFalse);
      });
    },
  );

  test('custom value formatting can replace the default display', () async {
    await testNocterm('custom review formatting', (tester) async {
      await tester.pumpComponent(
        SingleForm(
          onSuccess: (_) => null,
          children: [
            const TestCounterField(label: 'age', initialValue: 18),
            FormReview(
              valueFormatter: (field, value) =>
                  field.label == 'age' ? '$value years' : null,
            ),
          ],
        ),
      );

      expect(tester.terminalState.containsText('age: 18 years'), isTrue);
    });
  });

  test('host value formatting overrides field-specific formatting', () async {
    await testNocterm('host formatter precedence', (tester) async {
      await tester.pumpComponent(
        SingleForm(
          onSuccess: (_) => null,
          children: [
            const _FieldFormattedTextField(label: 'name', initialValue: 'Ada'),
            FormReview(
              valueFormatter: (field, value) =>
                  field.label == 'name' ? 'host:$value' : null,
            ),
          ],
        ),
      );

      expect(tester.terminalState.containsText('name: host:Ada'), isTrue);
      expect(tester.terminalState.containsText('name: field:Ada'), isFalse);
    });
  });

  test(
    'row, grouping, and group rendering seams can replace default presentation',
    () async {
      await testNocterm('review grouping seams', (tester) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: [
              const TestTextField(label: 'name', initialValue: 'Ada'),
              FormReview(
                rowBuilder: (context, row) => Text('custom ${row.label}'),
                groupRows: (rows) => {'custom group': rows},
                groupBuilder: (context, group, rows) => Column(
                  children: [
                    Text('replaced $group'),
                    for (final row in rows) Text('row ${row.label}'),
                  ],
                ),
              ),
            ],
          ),
        );

        expect(
          tester.terminalState.containsText('replaced custom group'),
          isTrue,
        );
        expect(tester.terminalState.containsText('row name'), isTrue);
        expect(tester.terminalState.containsText('name: Ada'), isFalse);
      });
    },
  );

  test(
    'rotating review is scoped to the active field set and identifies it',
    () async {
      await testNocterm('rotating form review', (tester) async {
        await tester.pumpComponent(
          RotatingForm(
            onSuccess: (_) => null,
            fieldSets: const [
              FieldSet(
                name: 'First',
                children: [
                  TestTextField(label: 'first name'),
                  FormReview(),
                ],
              ),
              FieldSet(
                name: 'Second',
                children: [
                  TestTextField(label: 'second name'),
                  FormReview(),
                ],
              ),
            ],
          ),
        );

        expect(tester.terminalState.containsText('Review (First)'), isTrue);
        expect(
          tester.terminalState.containsText('first name: (empty string)'),
          isTrue,
        );

        await tester.enterText('Ada');
        expect(tester.terminalState.containsText('first name: Ada'), isTrue);
      });
    },
  );
  test('field set editing groups rows by field set and Edit jumps back '
      'to that set', () async {
    await testNocterm('editable field set review', (tester) async {
      final controller = FormController();
      await tester.pumpComponent(
        PaginatedForm(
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
            FieldSet(
              name: 'Review',
              children: [FormReview(fieldSetEditing: true)],
            ),
          ],
        ),
      );

      await tester.enterText('Ada');
      // Next -> Contact, then tab past Back to Next -> Review.
      await tester.sendTab();
      await tester.sendEnter();
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendEnter();
      expect(tester.terminalState.containsText('Step 3/3: Review'), isTrue);
      expect(tester.terminalState.containsText('name: Ada'), isTrue);
      expect(
        tester.terminalState.containsText('email: (empty string)'),
        isTrue,
      );
      // Each earlier field set appears as an editable group.
      expect(tester.terminalState.containsText('Identity'), isTrue);
      expect(tester.terminalState.containsText('Contact'), isTrue);
      expect(tester.terminalState.containsText('Edit'), isTrue);

      // The first Edit action jumps straight back to Identity.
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
          onSuccess: (values) {
            submitted = values;
            return null;
          },
          fieldSets: const [
            FieldSet(
              name: 'Identity',
              children: [TestTextField(label: 'name')],
            ),
            FieldSet(
              name: 'Review',
              ownsSubmitAction: true,
              children: [
                FormReview(fieldSetEditing: true, submitLabel: 'Finish'),
              ],
            ),
          ],
        ),
      );

      await tester.enterText('Ada');
      await tester.sendTab();
      await tester.sendEnter();
      expect(tester.terminalState.containsText('Step 2/2: Review'), isTrue);
      expect(tester.terminalState.containsText('Finish'), isTrue);

      // Tab past the Identity group's Edit action to reach the
      // review's own submit action.
      await tester.sendTab();
      await tester.sendEnter();
      expect(submitted, {'name': 'Ada'});
    });
  });
}

class _ReviewObject {
  const _ReviewObject();

  @override
  String toString() => 'review-object';
}

class _FieldFormattedTextField extends TestTextField {
  const _FieldFormattedTextField({required super.label, super.initialValue});

  @override
  State<TestTextField> createState() => _FieldFormattedTextFieldState();
}

class _FieldFormattedTextFieldState extends TestTextFieldState {
  @override
  String? formatValue(Object? value) => 'field:$value';
}
