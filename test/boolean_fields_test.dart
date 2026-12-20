import 'package:nocterm/nocterm.dart';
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

void main() {
  group('CheckboxField', () {
    test('is a strict boolean and toggles with enter and space', () async {
      await testNocterm('checkbox field', (tester) async {
        await tester.pumpComponent(const CheckboxField(label: 'subscribe'));

        final state = tester.findState<CheckboxFieldState>();
        expect(state.value, isFalse);
        expect(state.readValue(), isFalse);
        expect(tester.terminalState.containsText('subscribe'), isTrue);

        await tester.sendKey(LogicalKey.space);
        expect(state.value, isTrue);
        await tester.sendEnter();
        expect(state.value, isFalse);
      });
    });

    test('initial value seeds the strict boolean answer', () async {
      await testNocterm('checkbox initial', (tester) async {
        await tester.pumpComponent(
          const CheckboxField(label: 'subscribe', initialValue: true),
        );

        expect(tester.findState<CheckboxFieldState>().value, isTrue);
      });
    });
  });

  group('SwitchField', () {
    test('is a strict boolean and toggles with enter and space', () async {
      await testNocterm('switch field', (tester) async {
        await tester.pumpComponent(const SwitchField(label: 'enabled'));

        final state = tester.findState<SwitchFieldState>();
        expect(state.value, isFalse);
        expect(state.readValue(), isFalse);
        expect(tester.terminalState.containsText('enabled'), isTrue);

        await tester.sendEnter();
        expect(state.value, isTrue);
        await tester.sendKey(LogicalKey.space);
        expect(state.value, isFalse);
      });
    });

    test('initial value seeds the strict boolean answer', () async {
      await testNocterm('switch initial', (tester) async {
        await tester.pumpComponent(
          const SwitchField(label: 'enabled', initialValue: true),
        );

        expect(tester.findState<SwitchFieldState>().value, isTrue);
      });
    });
  });

  group('ConfirmField', () {
    test('uses YesNo enum names as the default emitted words', () {
      final field = ConfirmField(label: 'confirm');

      expect(field.affirmativeWord, YesNo.yes.name);
      expect(field.negativeWord, YesNo.no.name);
    });

    test('is nullable and arrows move highlight without answering', () async {
      await testNocterm('confirm nullable', (tester) async {
        await tester.pumpComponent(ConfirmField(label: 'confirm'));

        final state = tester.findState<ConfirmFieldState>();
        expect(state.value, isNull);
        expect(state.readValue(), isNull);
        expect(tester.terminalState.containsText('confirm'), isTrue);
        expect(tester.terminalState.containsText('yes'), isTrue);
        expect(tester.terminalState.containsText('no'), isTrue);

        await tester.sendArrowRight();
        expect(state.value, isNull);
        expect(state.highlightedIndex, 1);
        await tester.sendEnter();
        expect(state.value, 'no');

        await tester.sendArrowLeft();
        expect(state.value, 'no');
        expect(state.highlightedIndex, 0);
        await tester.sendKey(LogicalKey.space);
        expect(state.value, 'yes');

        await sendCtrlU(tester);
        expect(state.value, isNull);
      });
    });

    test('Y and N answer directly', () async {
      await testNocterm('confirm word shortcuts', (tester) async {
        await tester.pumpComponent(ConfirmField(label: 'confirm'));

        final state = tester.findState<ConfirmFieldState>();
        await tester.sendKey(LogicalKey.keyY);
        expect(state.value, 'yes');
        await tester.sendKey(LogicalKey.keyN);
        expect(state.value, 'no');
      });
    });

    test('supports configurable affirmative and negative labels', () async {
      await testNocterm('confirm labels', (tester) async {
        await tester.pumpComponent(
          ConfirmField(
            label: 'confirm',
            affirmativeWord: 'Absolutely',
            negativeWord: 'Never',
          ),
        );

        expect(tester.terminalState.containsText('Absolutely'), isTrue);
        expect(tester.terminalState.containsText('Never'), isTrue);
      });
    });

    test('emits configured words rather than booleans', () async {
      await testNocterm('confirm emits configured words', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (values) {
              submitted = values;
              return null;
            },
            children: [
              ConfirmField(
                label: 'deployment decision',
                affirmativeWord: 'ship it',
                negativeWord: 'hold back',
              ),
            ],
          ),
        );

        final state = tester.findState<ConfirmFieldState>();
        expect(state.value, isNull);
        expect(tester.terminalState.containsText('ship it'), isTrue);
        expect(tester.terminalState.containsText('hold back'), isTrue);

        await tester.sendEnter();
        expect(state.value, 'ship it');
        expect(state.readValue(), 'ship it');
        await tester.sendArrowRight();
        await tester.sendEnter();
        expect(state.value, 'hold back');

        await tester.sendTab();
        await tester.sendEnter();
        expect(submitted, {'deployment decision': 'hold back'});
      });
    });

    test(
      'configured word first letters answer directly when distinct',
      () async {
        await testNocterm('confirm custom word shortcuts', (tester) async {
          await tester.pumpComponent(
            ConfirmField(
              label: 'deployment decision',
              affirmativeWord: 'approve',
              negativeWord: 'reject',
            ),
          );

          final state = tester.findState<ConfirmFieldState>();
          await tester.sendKeyEvent(
            const KeyboardEvent(logicalKey: LogicalKey.keyR, character: 'r'),
          );
          expect(state.value, 'reject');
          await tester.sendKeyEvent(
            const KeyboardEvent(logicalKey: LogicalKey.keyA, character: 'a'),
          );
          expect(state.value, 'approve');
        });
      },
    );

    test(
      'direct word shortcuts move the highlight to the answered word',
      () async {
        await testNocterm('confirm shortcut highlight', (tester) async {
          await tester.pumpComponent(
            ConfirmField(
              label: 'deployment decision',
              affirmativeWord: 'approve',
              negativeWord: 'reject',
            ),
          );

          final state = tester.findState<ConfirmFieldState>();
          await tester.sendKeyEvent(
            const KeyboardEvent(logicalKey: LogicalKey.keyR, character: 'r'),
          );
          expect(state.value, 'reject');
          expect(state.highlightedIndex, 1);

          await tester.sendEnter();
          expect(state.value, 'reject');
        });
      },
    );

    test(
      'non-BMP first letters use whole runes for shortcut availability',
      () async {
        await testNocterm('confirm non-BMP shortcuts', (tester) async {
          await tester.pumpComponent(
            ConfirmField(
              label: 'launch',
              affirmativeWord: '🚀 launch',
              negativeWord: '🚂 hold',
            ),
          );

          final state = tester.findState<ConfirmFieldState>();
          expect(
            state.fieldHelp.keys.map((help) => help.key),
            contains('Distinct first letters'),
          );

          await tester.sendKeyEvent(
            const KeyboardEvent(logicalKey: LogicalKey.keyL, character: '🚀'),
          );
          expect(state.value, '🚀 launch');
        });
      },
    );

    test(
      'direct-letter help is hidden when configured initials collide',
      () async {
        await testNocterm('confirm colliding shortcut help', (tester) async {
          await tester.pumpComponent(
            ConfirmField(
              label: 'visibility',
              affirmativeWord: 'public',
              negativeWord: 'private',
            ),
          );

          final helpKeys = tester
              .findState<ConfirmFieldState>()
              .fieldHelp
              .keys
              .map((help) => help.key)
              .toList();
          expect(helpKeys, isNot(contains('Distinct first letters')));
        });
      },
    );

    test('Ctrl+U clears even when a configured word starts with U', () async {
      await testNocterm('confirm ctrl clear precedence', (tester) async {
        await tester.pumpComponent(
          ConfirmField(
            label: 'deployment decision',
            affirmativeWord: 'undo',
            negativeWord: 'keep',
          ),
        );

        final state = tester.findState<ConfirmFieldState>();
        await tester.sendKeyEvent(
          const KeyboardEvent(logicalKey: LogicalKey.keyU, character: 'u'),
        );
        expect(state.value, 'undo');

        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.keyU,
            modifiers: ModifierKeys(ctrl: true),
          ),
        );
        expect(state.value, isNull);
      });
    });

    test('blank, duplicate, or unknown configured words are invalid', () {
      expect(
        () => ConfirmField(label: 'broken', affirmativeWord: ''),
        throwsArgumentError,
      );
      expect(
        () => ConfirmField(label: 'broken', affirmativeWord: ' yes'),
        throwsArgumentError,
      );
      expect(
        () => ConfirmField(
          label: 'broken',
          affirmativeWord: 'same',
          negativeWord: 'same',
        ),
        throwsArgumentError,
      );
      expect(
        () => ConfirmField(label: 'broken', initialValue: 'unknown'),
        throwsArgumentError,
      );
    });

    test('initial value seeds without controlling later edits', () async {
      await testNocterm('confirm initial', (tester) async {
        await tester.pumpComponent(
          ConfirmField(label: 'confirm', initialValue: 'yes'),
        );

        final state = tester.findState<ConfirmFieldState>();
        expect(state.value, 'yes');
        await tester.sendKey(LogicalKey.keyN);
        expect(state.value, 'no');
      });
    });
  });

  test('boolean and confirm fields participate in form aggregation', () async {
    await testNocterm('boolean form aggregation', (tester) async {
      Map<String, Object?>? submitted;
      await tester.pumpComponent(
        SingleForm(
          onSuccess: (values) {
            submitted = values;
            return null;
          },
          children: [
            const CheckboxField(label: 'subscribe'),
            const SwitchField(label: 'enabled', initialValue: true),
            ConfirmField(label: 'confirm', initialValue: 'no'),
          ],
        ),
      );

      // Toggle the first checkbox on, leave the switch seeded true, and
      // submit the nullable confirm field's seeded negative word.
      await tester.sendEnter();
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendEnter();

      expect(submitted, {'subscribe': true, 'enabled': true, 'confirm': 'no'});
    });
  });
}
