import 'package:nocterm/nocterm.dart' hide isEmpty;
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

import 'test_fields.dart';

const filterContactOptions = [
  ChoiceOption<String>(
    value: 'email',
    label: 'Email',
    description: 'Fastest response',
  ),
  ChoiceOption<String>(value: 'phone', label: 'Phone'),
  ChoiceOption<String>(value: 'letter', label: 'Letter', disabled: true),
];

void main() {
  group('FilterSelect', () {
    test(
      'opens a picker and commits only the highlighted enabled result',
      () async {
        await testNocterm('filter select basic commit', (tester) async {
          await tester.pumpComponent(
            FilterSelect<String>(
              label: 'contact',
              options: filterContactOptions,
            ),
          );

          final state = tester.findState<FilterSelectState<String>>();
          expect(state.value, isNull);
          expect(tester.terminalState.containsText('No selection'), isTrue);
          expect(tester.terminalState.containsText('Search options'), isFalse);

          await tester.sendEnter();
          expect(tester.terminalState.containsText('Search options'), isTrue);
          expect(tester.terminalState.containsText('Email'), isTrue);
          expect(tester.terminalState.containsText('Fastest response'), isTrue);
          expect(state.value, isNull);

          await tester.sendTab();
          await tester.sendArrowDown();
          expect(state.value, isNull);
          await tester.sendEnter();
          expect(state.value, 'phone');
          expect(state.readValue(), 'phone');
          expect(tester.terminalState.containsText('Search options'), isFalse);
          expect(tester.terminalState.containsText('Phone'), isTrue);
        });
      },
    );

    test(
      'long result lists keep the moving highlight visible in a bounded window',
      () async {
        await testNocterm('filter select result window', (tester) async {
          await tester.pumpComponent(
            FilterSelect<String>(
              label: 'number',
              options: [
                for (var index = 1; index <= 8; index++)
                  ChoiceOption(value: 'n$index', label: 'Option $index'),
              ],
            ),
          );

          await tester.sendEnter();
          expect(tester.terminalState.containsText('Option 1'), isTrue);
          expect(tester.terminalState.containsText('Option 6'), isFalse);

          await tester.sendTab();
          for (var index = 0; index < 5; index++) {
            await tester.sendArrowDown();
          }
          expect(tester.terminalState.containsText('Option 6'), isTrue);
          expect(tester.terminalState.containsText('Option 1'), isFalse);
          await tester.sendEnter();
          expect(tester.findState<FilterSelectState<String>>().value, 'n6');
        });
      },
    );

    test(
      'no-result and disabled-only states cannot change the answer',
      () async {
        await testNocterm('filter select inert result states', (tester) async {
          await tester.pumpComponent(
            FilterSelect<String>(
              label: 'contact',
              options: const [
                ChoiceOption(value: 'letter', label: 'Letter', disabled: true),
              ],
            ),
          );

          final state = tester.findState<FilterSelectState<String>>();
          await tester.sendEnter();
          expect(tester.terminalState.containsText('Letter'), isTrue);
          await tester.sendEnter(); // query -> results
          await tester.sendEnter(); // disabled-only result cannot be chosen
          expect(tester.terminalState.containsText('Search options'), isTrue);
          expect(state.value, isNull);

          await tester.sendKeyEvent(
            const KeyboardEvent(
              logicalKey: LogicalKey.tab,
              modifiers: ModifierKeys(shift: true),
            ),
          );
          await tester.enterText('zzz');
          expect(
            tester.terminalState.containsText('No results match the query'),
            isTrue,
          );
          await tester.sendEnter();
          await tester.sendEnter();
          expect(tester.terminalState.containsText('Search options'), isTrue);
          expect(state.value, isNull);
        });
      },
    );

    test(
      'filters labels and descriptions case-insensitively with literal spaces',
      () async {
        await testNocterm('filter select query semantics', (tester) async {
          await tester.pumpComponent(
            FilterSelect<String>(
              label: 'city',
              options: const [
                ChoiceOption(value: 'nyc', label: 'New York'),
                ChoiceOption(value: 'newark', label: 'Newark'),
                ChoiceOption(
                  value: 'albany',
                  label: 'Albany',
                  description: 'Upstate NEW york',
                ),
              ],
            ),
          );

          await tester.sendEnter();
          await tester.enterText('new york');
          final output = tester.terminalState.getText();
          expect(output, contains('New York'));
          expect(output, contains('Albany'));
          expect(output, isNot(contains('Newark')));

          await tester.sendEnter();
          await tester.sendEnter();
          expect(tester.findState<FilterSelectState<String>>().value, 'nyc');
        });
      },
    );

    test('shift-tab returns from results to the query', () async {
      await testNocterm('filter select shift tab query', (tester) async {
        await tester.pumpComponent(
          FilterSelect<String>(
            label: 'city',
            options: const [
              ChoiceOption(value: 'nyc', label: 'New York'),
              ChoiceOption(value: 'boston', label: 'Boston'),
            ],
          ),
        );

        await tester.sendEnter();
        await tester.sendTab();
        expect(tester.terminalState.containsText('Focus: results'), isTrue);
        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.tab,
            modifiers: ModifierKeys(shift: true),
          ),
        );
        expect(tester.terminalState.containsText('Focus: query'), isTrue);
        await tester.enterText('bos');
        expect(tester.terminalState.containsText('Boston'), isTrue);
        expect(tester.terminalState.containsText('New York'), isFalse);
      });
    });
  });

  group('FilterMultiSelect', () {
    test(
      'toggles highlighted results in selection order and confirms them',
      () async {
        await testNocterm('filter multi-select basic commit', (tester) async {
          await tester.pumpComponent(
            FilterMultiSelect<String>(
              label: 'topics',
              options: const [
                ChoiceOption(value: 'forms', label: 'Forms'),
                ChoiceOption(value: 'validation', label: 'Validation'),
                ChoiceOption(value: 'theming', label: 'Theming'),
              ],
            ),
          );

          final state = tester.findState<FilterMultiSelectState<String>>();
          expect(state.values, isNull);
          expect(tester.terminalState.containsText('No selections'), isTrue);

          await tester.sendEnter();
          await tester.sendTab();
          await tester.sendArrowDown();
          expect(state.values, isNull);
          await tester.sendKeyEvent(
            const KeyboardEvent(logicalKey: LogicalKey.space, character: ' '),
          );
          expect(state.values, isNull);
          await tester.sendArrowDown();
          await tester.sendKeyEvent(
            const KeyboardEvent(logicalKey: LogicalKey.space, character: ' '),
          );
          await tester.sendEnter();

          expect(state.values, ['validation', 'theming']);
          expect(state.readValue(), ['validation', 'theming']);
          expect(tester.terminalState.containsText('Validation'), isTrue);
          expect(tester.terminalState.containsText('Theming'), isTrue);
          expect(() => state.values!.add('forms'), throwsUnsupportedError);
        });
      },
    );

    test(
      'escape discards draft changes and filtering preserves hidden selections',
      () async {
        await testNocterm('filter multi-select escape and hidden selections', (
          tester,
        ) async {
          await tester.pumpComponent(
            FilterMultiSelect<String>(
              label: 'topics',
              initialValues: const ['forms'],
              options: const [
                ChoiceOption(value: 'forms', label: 'Forms'),
                ChoiceOption(value: 'validation', label: 'Validation'),
                ChoiceOption(value: 'theming', label: 'Theming'),
              ],
            ),
          );

          final state = tester.findState<FilterMultiSelectState<String>>();
          await tester.sendEnter();
          await tester.sendTab();
          await tester.sendArrowDown();
          await tester.sendKey(LogicalKey.space); // validation
          await tester.sendKeyEvent(
            const KeyboardEvent(
              logicalKey: LogicalKey.tab,
              modifiers: ModifierKeys(shift: true),
            ),
          );
          await tester.enterText('theming');
          expect('Forms'.allMatches(tester.terminalState.getText()).length, 1);
          await tester.sendEnter();
          await tester.sendKey(LogicalKey.space); // theming
          await tester.sendEnter();

          expect(state.values, ['forms', 'validation', 'theming']);

          await tester.sendEnter();
          await tester.sendTab();
          await tester.sendKey(
            LogicalKey.space,
          ); // remove visible theming in draft
          await tester.sendKeyEvent(
            const KeyboardEvent(logicalKey: LogicalKey.escape),
          );
          expect(state.values, ['forms', 'validation', 'theming']);
        });
      },
    );
  });

  test('confirming an explicitly cleared multiple selection preserves empty rather than null', () async {
    await testNocterm('filter multi-select cleared distinction', (
      tester,
    ) async {
      await tester.pumpComponent(
        FilterMultiSelect<String>(
          label: 'topics',
          options: const [ChoiceOption(value: 'forms', label: 'Forms')],
        ),
      );

      final state = tester.findState<FilterMultiSelectState<String>>();
      await tester.sendEnter();
      await tester.sendTab();
      await tester.sendKey(LogicalKey.space);
      await tester.sendKey(LogicalKey.space);
      await tester.sendEnter();
      expect(state.values, isNotNull);
      expect(state.values, isEmpty);
    });
  });

  test('live review shows committed answer values as they change', () async {
    await testNocterm('filter choice review values', (tester) async {
      await tester.pumpComponent(
        SingleForm(
          review: const FormReview(),
          onSuccess: (_) => null,
          children: [
            FilterSelect<String>(
              label: 'contact',
              options: filterContactOptions,
            ),
            FilterMultiSelect<String>(
              label: 'topics',
              options: const [
                ChoiceOption(value: 'forms', label: 'Forms'),
                ChoiceOption(value: 'validation', label: 'Validation'),
              ],
            ),
          ],
        ),
      );

      expect(tester.terminalState.containsText('"contact": null'), isTrue);
      await tester.sendEnter();
      await tester.sendTab();
      await tester.sendEnter();
      expect(tester.terminalState.containsText('"contact": "email"'), isTrue);

      await tester.sendTab();
      await tester.sendEnter();
      await tester.sendTab();
      await tester.sendKey(LogicalKey.space);
      await tester.sendEnter();
      expect(tester.terminalState.containsText('"topics": ['), isTrue);
      expect(tester.terminalState.containsText('"forms"'), isTrue);
    });
  });

  test(
    'an open picker keeps visual priority clear of following inline content',
    () async {
      await testNocterm('filter picker following content', (tester) async {
        await tester.pumpComponent(
          Column(
            children: [
              FilterSelect<String>(
                label: 'contact',
                options: filterContactOptions,
              ),
              const TestTextField(label: 'following'),
            ],
          ),
        );

        await tester.sendEnter();
        expect(
          tester.terminalState.findText('Search options:').length,
          greaterThan(0),
        );
        expect(tester.terminalState.findText('Email').length, greaterThan(0));
        final query = tester.terminalState.findText('Search options:').single;
        final following = tester.terminalState.findText('following').single;
        expect(following.y, greaterThan(query.y + 1));
      });
    },
  );

  test(
    'a constrained initial highlight is visible when the picker first opens',
    () async {
      await testNocterm(
        'filter picker constrained initial highlight',
        size: const Size(48, 9),
        (tester) async {
          await tester.pumpComponent(
            Column(
              children: [
                for (var i = 0; i < 5; i++) Text('filler $i'),
                FilterSelect<String>(
                  label: 'number',
                  initialValue: 'n8',
                  options: [
                    for (var index = 1; index <= 8; index++)
                      ChoiceOption(value: 'n$index', label: 'Option $index'),
                  ],
                ),
              ],
            ),
          );

          await tester.sendEnter();
          expect(
            tester.terminalState.findText('Option 8').length,
            greaterThan(0),
          );
        },
      );
    },
  );

  test('Ctrl+U clears committed answers while the picker is closed', () async {
    await testNocterm('filter choice clear answers', (tester) async {
      await tester.pumpComponent(
        FilterSelect<String>(
          label: 'contact',
          initialValue: 'email',
          options: filterContactOptions,
        ),
      );

      await tester.sendKeyEvent(
        const KeyboardEvent(
          logicalKey: LogicalKey.keyU,
          modifiers: ModifierKeys(ctrl: true),
        ),
      );
      expect(tester.findState<FilterSelectState<String>>().value, isNull);
      expect(tester.terminalState.containsText('No selection'), isTrue);

      await tester.pumpComponent(
        FilterMultiSelect<String>(
          label: 'topics',
          initialValues: const ['forms'],
          options: const [ChoiceOption(value: 'forms', label: 'Forms')],
        ),
      );
      await tester.sendKeyEvent(
        const KeyboardEvent(
          logicalKey: LogicalKey.keyU,
          modifiers: ModifierKeys(ctrl: true),
        ),
      );
      expect(tester.findState<FilterMultiSelectState<String>>().values, isNull);
      expect(tester.terminalState.containsText('No selections'), isTrue);
    });
  });

  test('picker anchors upward and shrinks results near the bottom of a small terminal', () async {
    await testNocterm(
      'filter picker bottom anchoring',
      size: const Size(48, 9),
      (tester) async {
        await tester.pumpComponent(
          Column(
            children: [
              for (var i = 0; i < 5; i++) Text('filler $i'),
              FilterSelect<String>(
                label: 'contact',
                options: filterContactOptions,
              ),
            ],
          ),
        );

        await tester.sendEnter();
        final summary = tester.terminalState.findText('No selection').single;
        final query = tester.terminalState.findText('Search options:').single;
        expect(query.y, lessThan(summary.y));
        expect(query.y, greaterThanOrEqualTo(0));
        expect(tester.terminalState.findText('Email').length, greaterThan(0));
      },
    );
  });

  group('filter choice contracts', () {
    test('seeds, duplicate rejection, and maximum selection behavior match choice fields', () async {
      expect(
        () => FilterSelect<String>(
          label: 'broken',
          options: const [
            ChoiceOption(value: 'same', label: 'One'),
            ChoiceOption(value: 'same', label: 'Two'),
          ],
        ),
        throwsArgumentError,
      );
      expect(
        () => FilterMultiSelect<String>(
          label: 'broken',
          options: const [
            ChoiceOption(value: 'same', label: 'One'),
            ChoiceOption(value: 'same', label: 'Two'),
          ],
        ),
        throwsArgumentError,
      );

      await testNocterm('filter choice seeds and maximum', (tester) async {
        await tester.pumpComponent(
          Column(
            children: [
              FilterSelect<String>(
                label: 'contact',
                initialValue: 'email',
                standaloneFocused: false,
                options: filterContactOptions,
              ),
              FilterMultiSelect<String>(
                label: 'topics',
                maxSelections: 1,
                options: const [
                  ChoiceOption(
                    value: 'forms',
                    label: 'Forms',
                    initiallySelected: true,
                  ),
                  ChoiceOption(value: 'validation', label: 'Validation'),
                ],
              ),
            ],
          ),
        );

        expect(tester.findState<FilterSelectState<String>>().value, 'email');
        final multi = tester.findState<FilterMultiSelectState<String>>();
        expect(multi.values, ['forms']);

        await tester.sendEnter();
        await tester.sendTab();
        await tester.sendArrowDown();
        await tester.sendKey(LogicalKey.space);
        expect(
          tester.terminalState.containsText('At most 1 selection'),
          isTrue,
        );
        await tester.sendEnter();
        expect(multi.values, ['forms']);
      });
    });
  });

  group('form integration', () {
    test(
      'picker keys stay in the field and submissions use typed answer shapes',
      () async {
        await testNocterm('filter choice form integration', (tester) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            SingleForm(
              onSuccess: (values) {
                submitted = values;
                return null;
              },
              children: [
                FilterSelect<String>(
                  label: 'contact',
                  options: filterContactOptions,
                ),
                FilterMultiSelect<String>(
                  label: 'topics',
                  options: const [
                    ChoiceOption(value: 'forms', label: 'Forms'),
                    ChoiceOption(value: 'validation', label: 'Validation'),
                  ],
                ),
              ],
            ),
          );

          final multi = tester.findState<FilterMultiSelectState<String>>();
          await tester.sendEnter(); // open single picker
          await tester.sendTab(); // picker results, not topics
          expect(multi.isFocused, isFalse);
          await tester.sendArrowDown();
          await tester.sendEnter(); // choose phone and close
          await tester.sendTab(); // now form focus moves to topics
          expect(multi.isFocused, isTrue);
          await tester.sendEnter();
          await tester.sendTab();
          await tester.sendKey(LogicalKey.space);
          await tester.sendEnter();
          await tester.sendTab(); // topics -> Submit
          await tester.sendEnter();

          expect(submitted, {
            'contact': 'phone',
            'topics': ['forms'],
          });
        });
      },
    );

    test(
      'paginated forms submit typed filter answers across field sets',
      () async {
        await testNocterm('filter choice paginated integration', (
          tester,
        ) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            PaginatedForm(
              onSuccess: (values) {
                submitted = values;
                return null;
              },
              fieldSets: [
                FieldSet(
                  name: 'Contact',
                  children: [
                    FilterSelect<String>(
                      label: 'contact',
                      options: filterContactOptions,
                    ),
                  ],
                ),
                FieldSet(
                  name: 'Topics',
                  children: [
                    FilterMultiSelect<String>(
                      label: 'topics',
                      options: const [
                        ChoiceOption(value: 'forms', label: 'Forms'),
                        ChoiceOption(value: 'validation', label: 'Validation'),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          );

          await tester.sendEnter();
          await tester.sendTab();
          await tester.sendEnter();
          await tester.sendTab(); // contact -> Next
          await tester.sendEnter();
          expect(tester.terminalState.containsText('Step 2/2: Topics'), isTrue);

          await tester.sendEnter();
          await tester.sendTab();
          await tester.sendKey(LogicalKey.space);
          await tester.sendEnter();
          await tester.sendTab(); // topics -> Back
          await tester.sendTab(); // Back -> Submit
          await tester.sendEnter();

          expect(submitted, {
            'contact': 'email',
            'topics': ['forms'],
          });
        });
      },
    );

    test(
      'rotating forms mount filter fields in independent field sets',
      () async {
        await testNocterm('filter choice rotating integration', (tester) async {
          RotatingFormSubmission? submission;
          await tester.pumpComponent(
            RotatingForm(
              onSuccess: (value) {
                submission = value;
                return null;
              },
              fieldSets: [
                FieldSet(
                  name: 'Contact',
                  children: [
                    FilterSelect<String>(
                      label: 'contact',
                      options: filterContactOptions,
                    ),
                  ],
                ),
                FieldSet(
                  name: 'Topics',
                  children: [
                    FilterMultiSelect<String>(
                      label: 'topics',
                      options: const [
                        ChoiceOption(value: 'forms', label: 'Forms'),
                        ChoiceOption(value: 'validation', label: 'Validation'),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          );

          await tester.sendEnter();
          await tester.sendTab();
          await tester.sendEnter();
          await tester.sendKeyEvent(
            const KeyboardEvent(
              logicalKey: LogicalKey.tab,
              modifiers: ModifierKeys(shift: true),
            ),
          );
          await tester.sendEnter(); // commit the Topics name action
          await tester.pump();
          expect(tester.terminalState.containsText('topics'), isTrue);

          await tester.sendEnter();
          await tester.sendTab();
          await tester.sendKey(LogicalKey.space);
          await tester.sendEnter();
          await tester.sendTab(); // topics -> Submit
          await tester.sendEnter();

          expect(submission?.formName, 'Topics');
          expect(submission?.values, {
            'topics': ['forms'],
          });
        });
      },
    );

    test('overflowing single forms keep the anchored picker inside the scroll viewport', () async {
      await testNocterm(
        'filter picker overflow viewport anchoring',
        size: const Size(60, 10),
        (tester) async {
          await tester.pumpComponent(
            SingleForm(
              onSuccess: (_) => null,
              children: [
                for (var i = 0; i < 5; i++) TestTextField(label: 'filler $i'),
                FilterSelect<String>(
                  label: 'contact',
                  options: filterContactOptions,
                ),
              ],
            ),
          );

          for (var i = 0; i < 5; i++) {
            await tester.sendTab();
          }
          expect(
            tester.terminalState.findText('No selection').length,
            greaterThan(0),
          );
          await tester.sendEnter();
          expect(
            tester.terminalState.findText('Search options:').length,
            greaterThan(0),
          );
          expect(tester.terminalState.findText('Email').length, greaterThan(0));
        },
      );
    });

    test(
      'generated form help describes the open picker focus-dependent keys',
      () async {
        await testNocterm('filter picker generated help', (tester) async {
          await tester.pumpComponent(
            SingleForm(
              onSuccess: (_) => null,
              children: [
                FilterMultiSelect<String>(
                  label: 'topics',
                  options: const [ChoiceOption(value: 'forms', label: 'Forms')],
                ),
              ],
            ),
          );

          await tester.sendEnter();
          await tester.sendKeyEvent(
            const KeyboardEvent(logicalKey: LogicalKey.f1),
          );
          final output = tester.terminalState.getText();
          expect(output, contains('topics — filter multi select'));
          expect(
            output,
            contains('Tab/Shift+Tab — Move between the query and results'),
          );
          expect(
            output,
            contains(
              'Space — Toggle the highlighted result while results are focused',
            ),
          );
          await tester.sendKeyEvent(
            const KeyboardEvent(logicalKey: LogicalKey.escape),
          );
          expect(tester.terminalState.containsText('Search options'), isTrue);
        });
      },
    );

    test(
      'an open picker prevents form navigation mode from taking keys',
      () async {
        await testNocterm('filter picker owns keys before navigation mode', (
          tester,
        ) async {
          await tester.pumpComponent(
            SingleForm(
              onSuccess: (_) => null,
              children: [
                FilterSelect<String>(
                  label: 'contact',
                  options: filterContactOptions,
                ),
              ],
            ),
          );

          await tester.sendEnter();
          await tester.sendKeyEvent(
            const KeyboardEvent(
              logicalKey: LogicalKey.keyX,
              modifiers: ModifierKeys(ctrl: true),
            ),
          );
          expect(tester.terminalState.containsText('NAV MODE'), isFalse);
          expect(tester.terminalState.containsText('Search options'), isTrue);
        });
      },
    );

    test('ASCII themes keep picker chrome printable ASCII', () async {
      await testNocterm('filter picker strict ascii', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.classicPlus,
            child: FilterMultiSelect<String>(
              label: 'topics',
              options: const [
                ChoiceOption(
                  value: 'forms',
                  label: 'Forms',
                  description: 'Composition',
                ),
              ],
            ),
          ),
        );

        await tester.sendEnter();
        final output = tester.terminalState.getText();
        for (final rune in output.runes) {
          expect(
            rune == 0x0a || (rune >= 0x20 && rune <= 0x7e),
            isTrue,
            reason:
                'picker chrome emitted non-ASCII rune U+${rune.toRadixString(16)}',
          );
        }
      });
    });
  });
}
