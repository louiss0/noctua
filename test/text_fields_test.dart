import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

void main() {
  group('single-line text input', () {
    test(
      'works standalone, renders its label, and preserves exact text',
      () async {
        await testNocterm('standalone text input', (tester) async {
          await tester.pumpComponent(
            const TextInput(label: 'name', initialValue: 'Ada'),
          );

          expect(tester.terminalState.containsText('name'), isTrue);
          expect(tester.terminalState.containsText('Ada'), isTrue);

          await tester.enterText('  Lovelace!');
          final state = tester.findState<TextInputState>();
          expect(state.text, 'Ada  Lovelace!');
          expect(state.readValue(), 'Ada  Lovelace!');
          expect(state.isFocused, isTrue);
        });
      },
    );

    test('registers with a form and emits the live exact answer', () async {
      await testNocterm('text input form registration', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (values) {
              submitted = values;
              return null;
            },
            children: const [
              TextInput(label: 'name'),
              TextInput(label: 'email', initialValue: 'ada@example'),
            ],
          ),
        );

        expect(tester.terminalState.containsText('> name'), isTrue);
        await tester.enterText('Ada');
        await tester.sendTab();
        expect(tester.terminalState.containsText('> email'), isTrue);
        await tester.sendTab();
        await tester.sendEnter();

        expect(submitted, {'name': 'Ada', 'email': 'ada@example'});
        expect(submitted!.keys.toList(), ['name', 'email']);
      });
    });
  });

  group('semantic single-line inputs', () {
    test('email, URL, and telephone preserve malformed text exactly', () async {
      await testNocterm('semantic exact text', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (values) {
              submitted = values;
              return null;
            },
            children: const [
              TextInput(label: 'email'),
              TextInput(label: 'url'),
              TextInput(label: 'phone'),
            ],
          ),
        );

        await tester.enterText(' not-an-email ');
        await tester.sendTab();
        await tester.enterText('example..com//');
        await tester.sendTab();
        await tester.enterText('call me maybe');
        await tester.sendTab();
        await tester.sendEnter();

        expect(submitted, {
          'email': ' not-an-email ',
          'url': 'example..com//',
          'phone': 'call me maybe',
        });
      });
    });
  });

  group('Enter behavior', () {
    test(
      'single-line plain Enter does not submit or change field sets',
      () async {
        await testNocterm('single-line enter ownership', (tester) async {
          var submissions = 0;
          await tester.pumpComponent(
            PaginatedForm(
              onSuccess: (_) {
                submissions++;
                return null;
              },
              fieldSets: const [
                FieldSet(
                  name: 'Input',
                  children: [TextInput(label: 'name')],
                ),
                FieldSet(name: 'Other', children: []),
              ],
            ),
          );

          await tester.sendEnter();

          expect(tester.terminalState.containsText('Step 1/2: Input'), isTrue);
          expect(submissions, 0);
          expect(tester.findState<TextInputState>().text, '');
        });
      },
    );

    test(
      'multiline plain Enter inserts a newline without changing field sets',
      () async {
        await testNocterm('multiline enter ownership', (tester) async {
          var submissions = 0;
          await tester.pumpComponent(
            PaginatedForm(
              onSuccess: (_) {
                submissions++;
                return null;
              },
              fieldSets: const [
                FieldSet(
                  name: 'Feedback',
                  children: [
                    MultilineTextInput(
                      label: 'feedback',
                      initialValue: 'first',
                      maxLines: 4,
                    ),
                  ],
                ),
                FieldSet(name: 'Other', children: []),
              ],
            ),
          );

          await tester.sendEnter();
          await tester.enterText('second');

          expect(
            tester.terminalState.containsText('Step 1/2: Feedback'),
            isTrue,
          );
          expect(submissions, 0);
          expect(tester.findState<TextInputState>().text, 'first\nsecond');
        });
      },
    );

    test(
      'multiline suggestion arrows preserve interior vertical cursor movement',
      () async {
        await testNocterm('multiline suggestion cursor movement', (
          tester,
        ) async {
          await tester.pumpComponent(
            const MultilineTextInput(
              label: 'notes',
              initialValue: 'first\nsecond\nthird',
              suggestions: [
                TextSuggestion(label: 'first\nsecond\nthird template'),
              ],
            ),
          );

          final state = tester.findState<TextInputState>();
          final initialOffset = state.controller.selection.extentOffset;
          await tester.sendArrowUp();
          expect(
            state.controller.selection.extentOffset,
            isNot(initialOffset),
            reason: 'Arrow Up should move the cursor inside multiline text',
          );
        });
      },
    );

    test('multiline suggestions expose one coherent Enter help row', () async {
      await testNocterm('multiline suggestion key help', (tester) async {
        await tester.pumpComponent(
          const MultilineTextInput(
            label: 'closing note',
            suggestions: [TextSuggestion(label: 'No further action')],
          ),
        );

        final enterHelp = tester
            .findState<TextInputState>()
            .fieldHelp
            .keys
            .where((help) => help.key == 'Enter')
            .toList();
        expect(enterHelp, hasLength(1));
        expect(enterHelp.single.description, contains('newline'));
        expect(enterHelp.single.description, contains('suggestion'));
      });
    });

    test('multiline input accepts a highlighted optional suggestion', () async {
      await testNocterm('multiline suggestion acceptance', (tester) async {
        await tester.pumpComponent(
          const MultilineTextInput(
            label: 'closing note',
            suggestions: [
              TextSuggestion(label: 'No further action'),
              TextSuggestion(
                label: 'Needs follow-up',
                value: 'follow-up required\nnext: assign owner',
              ),
            ],
          ),
        );

        expect(tester.terminalState.containsText('Needs follow-up'), isTrue);
        await tester.sendArrowDown();
        await tester.sendArrowDown();
        expect(tester.terminalState.containsText('> Needs follow-up'), isTrue);

        await tester.sendEnter();
        expect(
          tester.findState<TextInputState>().text,
          'follow-up required\nnext: assign owner',
        );
      });
    });
  });

  group('password input', () {
    test(
      'masks only the display while the exact text remains the answer',
      () async {
        await testNocterm('password masking', (tester) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            SingleForm(
              onSuccess: (values) {
                submitted = values;
                return null;
              },
              children: const [
                PasswordInput(label: 'password', initialValue: 'secret'),
              ],
            ),
          );

          expect(tester.terminalState.containsText('••••••'), isTrue);
          expect(tester.terminalState.containsText('secret'), isFalse);
          expect(tester.findState<TextInputState>().text, 'secret');

          await tester.sendTab();
          await tester.sendEnter();
          expect(submitted, {'password': 'secret'});
        });
      },
    );
  });

  group('optional text suggestions', () {
    test(
      'highlights, accepts, and inserts the app-supplied suggestion value',
      () async {
        await testNocterm('suggestion acceptance', (tester) async {
          await tester.pumpComponent(
            const TextInput(
              label: 'city',
              suggestions: [
                TextSuggestion(label: 'London', value: 'LON'),
                TextSuggestion(label: 'Lisbon', value: 'LIS'),
                TextSuggestion(label: 'Paris', value: 'PAR'),
              ],
            ),
          );

          expect(tester.terminalState.containsText('London'), isTrue);
          expect(tester.terminalState.containsText('> London'), isFalse);

          await tester.sendArrowDown();
          expect(tester.terminalState.containsText('> London'), isTrue);
          await tester.sendArrowDown();
          expect(tester.terminalState.containsText('> Lisbon'), isTrue);

          await tester.sendEnter();
          final state = tester.findState<TextInputState>();
          expect(state.text, 'LIS');
          expect(tester.terminalState.containsText('> Lisbon'), isFalse);
        });
      },
    );

    test('modified arrow keys do not move the suggestion highlight', () async {
      await testNocterm('suggestion modified arrows', (tester) async {
        await tester.pumpComponent(
          const TextInput(
            label: 'city',
            suggestions: [TextSuggestion(label: 'London')],
          ),
        );

        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.arrowDown,
            modifiers: ModifierKeys(ctrl: true),
          ),
        );
        expect(tester.terminalState.containsText('> London'), isFalse);

        await tester.sendArrowDown();
        expect(tester.terminalState.containsText('> London'), isTrue);
      });
    });

    test(
      'escape dismisses hints and arbitrary unmatched free text remains',
      () async {
        await testNocterm('suggestion free text', (tester) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            SingleForm(
              onSuccess: (values) {
                submitted = values;
                return null;
              },
              children: const [
                TextInput(
                  label: 'city',
                  suggestions: [TextSuggestion(label: 'London')],
                ),
              ],
            ),
          );

          expect(tester.terminalState.containsText('London'), isTrue);
          await tester.sendEscape();
          expect(tester.terminalState.containsText('London'), isFalse);

          await tester.enterText('nowhere');
          await tester.sendTab();
          await tester.sendEnter();
          expect(submitted, {'city': 'nowhere'});
        });
      },
    );

    test(
      'typing filters hints by label without constraining the answer',
      () async {
        await testNocterm('suggestion filtering', (tester) async {
          await tester.pumpComponent(
            const TextInput(
              label: 'city',
              suggestions: [
                TextSuggestion(label: 'London'),
                TextSuggestion(label: 'Lisbon'),
                TextSuggestion(label: 'Paris'),
              ],
            ),
          );

          await tester.enterText('li');
          expect(tester.terminalState.containsText('Lisbon'), isTrue);
          expect(tester.terminalState.containsText('London'), isFalse);
          expect(tester.terminalState.containsText('Paris'), isFalse);
          expect(tester.findState<TextInputState>().text, 'li');
        });
      },
    );
  });

  group('initial values', () {
    test('seed state instead of controlling it across rebuilds', () async {
      await testNocterm('initial value seeding', (tester) async {
        await tester.pumpComponent(const _SeedHarness());

        await tester.enterText(' typed');
        expect(tester.findState<TextInputState>().text, 'seed typed');

        tester.findState<_SeedHarnessState>().changeInitial('replacement');
        await tester.pump();
        expect(tester.findState<TextInputState>().text, 'seed typed');
      });
    });
  });
}

class _SeedHarness extends StatefulComponent {
  const _SeedHarness();

  @override
  State createState() => _SeedHarnessState();
}

class _SeedHarnessState extends State<_SeedHarness> {
  String initial = 'seed';

  void changeInitial(String value) {
    setState(() => initial = value);
  }

  @override
  Component build(BuildContext context) {
    return TextInput(label: 'name', initialValue: initial);
  }
}
