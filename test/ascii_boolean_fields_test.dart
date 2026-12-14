import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

AsciiFrameGlyphs _frame({
  String topLeft = '+',
  String topRight = '+',
  String bottomLeft = '+',
  String bottomRight = '+',
  String horizontal = '-',
  String vertical = '|',
}) {
  return AsciiFrameGlyphs(
    topLeft: topLeft,
    topRight: topRight,
    bottomLeft: bottomLeft,
    bottomRight: bottomRight,
    horizontal: horizontal,
    vertical: vertical,
  );
}

AsciiSkin _booleanSkin({
  AsciiFrameGlyphs? controlFrame,
  AsciiFrameGlyphs? focusedControlFrame,
  String focusMarker = '>',
  String radioSelected = '(*)',
  String radioUnselected = '( )',
  String checkboxChecked = '[x]',
  String checkboxUnchecked = '[ ]',
  AsciiControlBorderArrangement controlBorderArrangement =
      AsciiControlBorderArrangement.fullBox,
}) {
  return AsciiSkin(
    controlFrame: controlFrame ?? _frame(),
    focusedControlFrame: focusedControlFrame ?? _frame(horizontal: '='),
    shellFrame: _frame(),
    focusedShellFrame: _frame(horizontal: '='),
    horizontalDivider: '-',
    verticalDivider: '|',
    focusMarker: focusMarker,
    radioSelected: radioSelected,
    radioUnselected: radioUnselected,
    checkboxChecked: checkboxChecked,
    checkboxUnchecked: checkboxUnchecked,
    selectOpen: '^',
    selectClosed: 'v',
    rangeStart: '[',
    rangeEnd: ']',
    rangeFill: '=',
    rangeEmpty: '-',
    rangeKnob: 'o',
    rangeScaleTick: '|',
    stepperDecrement: '[-]',
    stepperIncrement: '[+]',
    progressFilled: '#',
    progressEmpty: '-',
    stepDone: '[x]',
    stepCurrent: '[>]',
    stepUpcoming: '[ ]',
    passwordMask: '*',
    ellipsis: '...',
    treeBranch: '+-',
    treeLastBranch: '+-',
    selectedSwatchMarker: '*',
    validationMarker: '-',
    actionPrefix: '[',
    actionSuffix: ']',
    controlBorderArrangement: controlBorderArrangement,
  );
}

Future<void> _sendCtrlU(NoctermTester tester) {
  return tester.sendKeyEvent(
    const KeyboardEvent(
      logicalKey: LogicalKey.keyU,
      modifiers: ModifierKeys(ctrl: true),
    ),
  );
}

void main() {
  group('compatibility mode', () {
    test('no ASCII scope preserves existing boolean output markers', () async {
      await testNocterm('ascii boolean compatibility', (tester) async {
        await tester.pumpComponent(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CheckboxField(label: 'subscribe'),
              const SwitchField(label: 'enabled'),
              ConfirmField(label: 'confirm', initialValue: 'yes'),
            ],
          ),
        );

        final output = tester.terminalState.getText();
        expect(output, contains('[ ] unchecked'));
        expect(output, contains('[off] disabled'));
        expect(output, contains('●'));
        expect(output, contains('○'));
      });
    });
  });

  group('universal ASCII skins', () {
    test(
      'checkbox and confirm markers route through the active skin',
      () async {
        await testNocterm('ascii boolean skin markers', (tester) async {
          final skin = _booleanSkin(
            controlFrame: _frame(
              topLeft: '%',
              topRight: '%',
              bottomLeft: '%',
              bottomRight: '%',
              vertical: '!',
            ),
            focusedControlFrame: _frame(
              topLeft: '%',
              topRight: '%',
              bottomLeft: '%',
              bottomRight: '%',
              horizontal: '=',
              vertical: '!',
            ),
            checkboxChecked: '<x>',
            checkboxUnchecked: '< >',
            radioSelected: '{*}',
            radioUnselected: '{ }',
          );
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemeProfile(skin: skin),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CheckboxField(label: 'subscribe', initialValue: true),
                  ConfirmField(label: 'confirm', initialValue: 'no'),
                ],
              ),
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('<x> checked'));
          expect(output, contains('{ } yes'));
          expect(output, contains('{*} no'));
          expect(output, contains('%'));
          expect(output, isNot(contains('●')));
          expect(output, isNot(contains('○')));
        });
      },
    );

    test(
      'representative foundational skins supply boolean state markers',
      () async {
        final skins = {
          'classic plus': AsciiSkins.classicPlus,
          'star console': AsciiSkins.starConsole,
          'soft slash': AsciiSkins.softSlash,
          'pipe ledger': AsciiSkins.pipeLedger,
          'underscore typeform': AsciiSkins.underscoreTypeform,
        };

        for (final entry in skins.entries) {
          await testNocterm('ascii ${entry.key} boolean skin', (tester) async {
            await tester.pumpComponent(
              AsciiThemeScope(
                profile: AsciiThemeProfile(skin: entry.value),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CheckboxField(label: 'subscribe', initialValue: true),
                    ConfirmField(label: 'confirm', initialValue: 'yes'),
                  ],
                ),
              ),
            );

            final output = tester.terminalState.getText();
            expect(output, contains('${entry.value.checkboxChecked} checked'));
            expect(output, contains('${entry.value.radioSelected} yes'));
            expect(output, isNot(contains('●')));
            expect(output, isNot(contains('○')));
          });
        }
      },
    );

    test('foundational control arrangements frame boolean controls', () async {
      await testNocterm('ascii pipe ledger boolean frame', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.pipeLedger,
            child: const CheckboxField(
              label: 'subscribe',
              initialValue: true,
              standaloneFocused: false,
            ),
          ),
        );

        expect(tester.terminalState.getText(), contains('| [x] checked |'));
      });

      await testNocterm('ascii underscore boolean frame', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.underscoreTypeform,
            child: const CheckboxField(
              label: 'subscribe',
              initialValue: true,
              standaloneFocused: false,
            ),
          ),
        );

        expect(tester.terminalState.getText(), contains(RegExp(r'_{5,}')));
      });
    });

    test(
      'ASCII boolean interaction and submission contracts are unchanged',
      () async {
        await testNocterm('ascii boolean interaction regression', (
          tester,
        ) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: SingleForm(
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
            ),
          );

          await tester.sendEnter();
          await tester.sendTab();
          await tester.sendTab();
          await tester.sendTab();
          await tester.sendEnter();

          expect(submitted, {
            'subscribe': true,
            'enabled': true,
            'confirm': 'no',
          });
        });
      },
    );
  });

  group('Cockpit Checklist', () {
    test(
      'uses checklist and on/off language for standalone boolean state',
      () async {
        await testNocterm('ascii cockpit standalone booleans', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.cockpitChecklist,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CheckboxField(label: 'subscribe', initialValue: true),
                  SwitchField(label: 'enabled'),
                ],
              ),
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('[x] checked [ON]'));
          expect(output, contains('[ ] disabled [off]'));
        });
      },
    );

    test(
      'preserves confirm nullability while presenting cockpit state rows',
      () async {
        await testNocterm('ascii cockpit confirm', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.cockpitChecklist,
              child: ConfirmField(label: 'confirm'),
            ),
          );

          final state = tester.findState<ConfirmFieldState>();
          expect(state.value, isNull);
          expect(tester.terminalState.getText(), contains('[ ] yes [off]'));
          expect(tester.terminalState.getText(), contains('[ ] no [off]'));

          await tester.sendArrowRight();
          expect(state.value, isNull);
          await tester.sendEnter();
          expect(state.value, 'no');
          expect(tester.terminalState.getText(), contains('[x] no [ON]'));
        });
      },
    );
  });

  group('Radio Dial confirm treatment', () {
    test(
      'uses radio markers and a moving tuner without checkbox semantics',
      () async {
        await testNocterm('ascii radio dial confirm', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.radioDial,
              child: ConfirmField(label: 'confirm'),
            ),
          );

          final state = tester.findState<ConfirmFieldState>();
          expect(state.value, isNull);
          expect(tester.terminalState.getText(), contains('( ) yes'));
          expect(tester.terminalState.getText(), contains('( ) no'));
          expect(tester.terminalState.getText(), isNot(contains('[x] yes')));
          expect('^'.allMatches(tester.terminalState.getText()), hasLength(1));

          final initialTunerX = tester.terminalState.findText('^').first.x;
          await tester.sendArrowRight();
          expect(state.value, isNull);
          final movedTunerX = tester.terminalState.findText('^').first.x;
          expect(movedTunerX, greaterThan(initialTunerX));

          await tester.sendEnter();
          expect(state.value, 'no');
          expect(tester.terminalState.getText(), contains('(*) no'));
        });
      },
    );
  });

  group('fallback, strict output, and user text', () {
    test('unsupported component treatments fall back to the composed ordinary skin', () async {
      await testNocterm('ascii boolean neutral fallback', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemeProfile(
              skin: AsciiSkins.starConsole,
              componentTreatments: const [AsciiComponentTreatment.gaugeCluster],
            ),
            child: const CheckboxField(label: 'subscribe', initialValue: true),
          ),
        );

        final output = tester.terminalState.getText();
        expect(output, contains('[*] checked'));
        expect(output, isNot(contains('[ON]')));
        expect(output, isNot(contains('[-]')));
        expect(output, isNot(contains('[+]')));
      });
    });

    test('controlled ASCII user text yields strict ASCII output', () async {
      await testNocterm('ascii boolean strict output', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.classicPlus,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CheckboxField(label: 'subscribe'),
                const SwitchField(label: 'enabled'),
                ConfirmField(label: 'confirm'),
              ],
            ),
          ),
        );

        for (final rune in tester.terminalState.getText().runes) {
          expect(
            rune,
            lessThanOrEqualTo(0x7f),
            reason: 'ASCII boolean output emitted a non-ASCII rune',
          );
        }
      });
    });

    test(
      'user-supplied Unicode labels and choice text are preserved',
      () async {
        await testNocterm('ascii boolean unicode user text', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: ConfirmField(
                label: 'confirmación 雪',
                affirmativeWord: 'Oui 雪',
                negativeWord: '非',
              ),
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('confirmación 雪'));
          expect(output, contains('Oui 雪'));
          expect(output, contains('非'));
        });
      },
    );
  });

  test('confirm keyboard contract is unchanged under ASCII theming', () async {
    await testNocterm('ascii confirm keyboard contract', (tester) async {
      await tester.pumpComponent(
        AsciiThemeScope(
          profile: AsciiThemePresets.classicPlus,
          child: ConfirmField(label: 'confirm'),
        ),
      );

      final state = tester.findState<ConfirmFieldState>();
      expect(state.value, isNull);

      await tester.sendArrowRight();
      expect(state.highlightedIndex, 1);
      expect(state.value, isNull);
      await tester.sendEnter();
      expect(state.value, 'no');

      await tester.sendKey(LogicalKey.keyY);
      expect(state.value, 'yes');
      await tester.sendKey(LogicalKey.keyN);
      expect(state.value, 'no');
      await _sendCtrlU(tester);
      expect(state.value, isNull);
    });
  });
}
