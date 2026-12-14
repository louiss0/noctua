import 'package:nocterm/nocterm.dart' hide isEmpty;
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

Future<void> sendCtrlU(NoctermTester tester) {
  return tester.sendKeyEvent(
    const KeyboardEvent(
      logicalKey: LogicalKey.keyU,
      modifiers: ModifierKeys(ctrl: true),
    ),
  );
}

const contactOptions = [
  ChoiceOption<String>(
    value: 'email',
    label: 'Email',
    description: 'Fastest response',
  ),
  ChoiceOption<String>(value: 'phone', label: 'Phone'),
  ChoiceOption<String>(value: 'letter', label: 'Letter', disabled: true),
];

const topicOptions = [
  ChoiceOption<String>(value: 'forms', label: 'Forms'),
  ChoiceOption<String>(value: 'validation', label: 'Validation'),
  ChoiceOption<String>(value: 'theming', label: 'Theming'),
];

void main() {
  group('Select', () {
    test('owns a typed nullable answer and arrows do not commit', () async {
      await testNocterm('select state', (tester) async {
        await tester.pumpComponent(
          Select<String>(label: 'contact', options: contactOptions),
        );

        final state = tester.findState<SelectState<String>>();
        expect(state.value, isNull);
        expect(state.readValue(), isNull);
        expect(tester.terminalState.containsText('contact'), isTrue);
        expect(tester.terminalState.containsText('Email'), isTrue);
        expect(tester.terminalState.containsText('Fastest response'), isTrue);

        await tester.sendArrowDown();
        expect(state.value, isNull);
        await tester.sendEnter();
        expect(state.value, 'phone');
        expect(state.readValue(), 'phone');

        await sendCtrlU(tester);
        expect(state.value, isNull);
      });
    });

    test('skips disabled options during keyboard movement', () async {
      await testNocterm('select disabled movement', (tester) async {
        await tester.pumpComponent(
          Select<String>(label: 'contact', options: contactOptions),
        );

        final state = tester.findState<SelectState<String>>();
        expect(state.highlightedIndex, 0);
        await tester.sendArrowDown();
        expect(state.highlightedIndex, 1);
        await tester.sendArrowDown();
        expect(state.highlightedIndex, 0);
      });
    });

    test('initial value seeds rather than controls the answer', () async {
      await testNocterm('select initial value', (tester) async {
        await tester.pumpComponent(
          Select<String>(
            label: 'contact',
            options: contactOptions,
            initialValue: 'email',
          ),
        );

        final state = tester.findState<SelectState<String>>();
        expect(state.value, 'email');
        await tester.sendArrowDown();
        await tester.sendKey(LogicalKey.space);
        expect(state.value, 'phone');
      });
    });

    test('duplicate option values are invalid', () {
      expect(
        () => Select<String>(
          label: 'broken',
          options: const [
            ChoiceOption(value: 'same', label: 'One'),
            ChoiceOption(value: 'same', label: 'Two'),
          ],
        ),
        throwsArgumentError,
      );
    });
  });

  group('MultiSelect', () {
    test('is null until touched and preserves user selection order', () async {
      await testNocterm('multi-select order', (tester) async {
        await tester.pumpComponent(
          MultiSelect<String>(label: 'topics', options: topicOptions),
        );

        final state = tester.findState<MultiSelectState<String>>();
        expect(state.values, isNull);
        expect(state.readValue(), isNull);

        await tester.sendArrowDown();
        await tester.sendKey(LogicalKey.space);
        expect(state.values, ['validation']);
        await tester.sendArrowDown();
        await tester.sendKey(LogicalKey.space);
        expect(state.values, ['validation', 'theming']);
        expect(state.readValue(), ['validation', 'theming']);

        final exposed = state.values!;
        expect(() => exposed.add('forms'), throwsUnsupportedError);

        await tester.sendArrowUp();
        await tester.sendKey(LogicalKey.space);
        expect(state.values, ['theming']);
        await tester.sendArrowDown();
        await tester.sendKey(LogicalKey.space);
        expect(state.values, isEmpty);

        await sendCtrlU(tester);
        expect(state.values, isNull);
      });
    });

    test('deduplicates initial values in first-selection order', () async {
      await testNocterm('checkbox initial order', (tester) async {
        await tester.pumpComponent(
          MultiSelect<String>(
            label: 'topics',
            options: topicOptions,
            initialValues: const ['theming', 'forms', 'theming'],
          ),
        );

        final state = tester.findState<MultiSelectState<String>>();
        expect(state.values, ['theming', 'forms']);
      });
    });

    test('prevents selections above the configured maximum', () async {
      await testNocterm('checkbox maximum', (tester) async {
        await tester.pumpComponent(
          MultiSelect<String>(
            label: 'topics',
            options: topicOptions,
            maxSelections: 1,
          ),
        );

        final state = tester.findState<MultiSelectState<String>>();
        await tester.sendKey(LogicalKey.space);
        expect(state.values, ['forms']);
        await tester.sendArrowDown();
        await tester.sendKey(LogicalKey.space);
        expect(state.values, ['forms']);
        expect(
          tester.terminalState.containsText('At most 1 selection'),
          isTrue,
        );
      });
    });
  });

  group('choice marker styles', () {
    test(
      'select supports radio checkbox bullet arrow and star markers',
      () async {
        await testNocterm('select marker styles', (tester) async {
          await tester.pumpComponent(
            Column(
              children: [
                Select<String>(
                  label: 'radio style',
                  options: contactOptions,
                  initialValue: 'email',
                ),
                Select<String>(
                  label: 'checkbox style',
                  options: contactOptions,
                  initialValue: 'email',
                  markerStyle: ChoiceMarkerStyle.checkbox,
                ),
                Select<String>(
                  label: 'bullet style',
                  options: contactOptions,
                  initialValue: 'email',
                  markerStyle: ChoiceMarkerStyle.bullet,
                ),
                Select<String>(
                  label: 'arrow style',
                  options: contactOptions,
                  initialValue: 'email',
                  markerStyle: ChoiceMarkerStyle.arrow,
                ),
                Select<String>(
                  label: 'star style',
                  options: contactOptions,
                  initialValue: 'email',
                  markerStyle: ChoiceMarkerStyle.star,
                ),
              ],
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('(•) Email'));
          expect(output, contains('[x] Email'));
          expect(output, contains('● Email'));
          expect(output, contains('▶ Email'));
          expect(output, contains('★ Email'));
          expect(output, contains('( ) Phone'));
          expect(output, contains('[ ] Phone'));
          expect(output, contains('○ Phone'));
          expect(output, contains('▷ Phone'));
          expect(output, contains('☆ Phone'));
        });
      },
    );

    test(
      'multi-select supports alternative markers without changing behavior',
      () async {
        await testNocterm('multi-select radio marker style', (tester) async {
          await tester.pumpComponent(
            MultiSelect<String>(
              label: 'topics',
              options: topicOptions,
              initialValues: const ['forms'],
              markerStyle: ChoiceMarkerStyle.radio,
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('(•) Forms'));
          expect(output, contains('( ) Validation'));
        });

        await testNocterm('multi-select star marker style', (tester) async {
          await tester.pumpComponent(
            MultiSelect<String>(
              label: 'topics',
              options: topicOptions,
              initialValues: const ['forms'],
              markerStyle: ChoiceMarkerStyle.star,
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('★ Forms'));
          expect(output, contains('☆ Validation'));

          final state = tester.findState<MultiSelectState<String>>();
          await tester.sendArrowDown();
          await tester.sendKey(LogicalKey.space);
          expect(state.values, ['forms', 'validation']);
        });
      },
    );
  });

  group('choice contract details', () {
    test('initial-selection flags seed but do not control answers', () async {
      await testNocterm('initial-selection flags', (tester) async {
        await tester.pumpComponent(
          Column(
            children: [
              Select<String>(
                label: 'contact',
                options: const [
                  ChoiceOption(value: 'email', label: 'Email'),
                  ChoiceOption(
                    value: 'phone',
                    label: 'Phone',
                    initiallySelected: true,
                  ),
                ],
              ),
              MultiSelect<String>(
                label: 'topics',
                options: const [
                  ChoiceOption(
                    value: 'forms',
                    label: 'Forms',
                    initiallySelected: true,
                  ),
                  ChoiceOption(value: 'validation', label: 'Validation'),
                  ChoiceOption(
                    value: 'theming',
                    label: 'Theming',
                    initiallySelected: true,
                  ),
                ],
              ),
            ],
          ),
        );

        expect(tester.findState<SelectState<String>>().value, 'phone');
        expect(tester.findState<MultiSelectState<String>>().values, [
          'forms',
          'theming',
        ]);
      });
    });

    test('horizontal select lists use left and right movement', () async {
      await testNocterm('horizontal select', (tester) async {
        await tester.pumpComponent(
          Select<String>(
            label: 'contact',
            options: contactOptions,
            horizontal: true,
          ),
        );

        final state = tester.findState<SelectState<String>>();
        await tester.sendArrowRight();
        expect(state.highlightedIndex, 1);
        expect(state.value, isNull);
        await tester.sendEnter();
        expect(state.value, 'phone');
        await tester.sendArrowLeft();
        expect(state.value, 'phone');
        await tester.sendEnter();
        expect(state.value, 'email');
      });
    });

    test('missing seeded multiple-choice values are preserved', () async {
      await testNocterm('missing seeded choice', (tester) async {
        await tester.pumpComponent(
          MultiSelect<String>(
            label: 'topics',
            options: topicOptions,
            initialValues: const ['missing'],
          ),
        );

        final state = tester.findState<MultiSelectState<String>>();
        await tester.sendKey(LogicalKey.space);
        expect(state.values, ['missing', 'forms']);
        await tester.sendKey(LogicalKey.space);
        expect(state.values, ['missing']);
      });
    });
  });

  test(
    'select and multi-select participate in form aggregation with typed values',
    () async {
      await testNocterm('choice form aggregation', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (values) {
              submitted = values;
              return null;
            },
            children: [
              Select<String>(label: 'contact', options: contactOptions),
              MultiSelect<String>(label: 'topics', options: topicOptions),
            ],
          ),
        );

        await tester.sendEnter();
        await tester.sendTab();
        await tester.sendKey(LogicalKey.space);
        await tester.sendTab();
        await tester.sendEnter();

        expect(submitted, {
          'contact': 'email',
          'topics': ['forms'],
        });
        expect(
          () => (submitted!['topics']! as List).add('bad'),
          throwsUnsupportedError,
        );
      });
    },
  );
}
