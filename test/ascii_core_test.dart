import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

AsciiFrameGlyphs coreFrame({String horizontal = '-'}) {
  return AsciiFrameGlyphs(
    topLeft: '+',
    topRight: '+',
    bottomLeft: '+',
    bottomRight: '+',
    horizontal: horizontal,
    vertical: '|',
  );
}

AsciiSkin coreSkin({
  AsciiControlBorderArrangement controlBorderArrangement =
      AsciiControlBorderArrangement.fullBox,
  String focusMarker = '>',
  String actionPrefix = '[',
  String actionSuffix = ']',
}) {
  return AsciiSkin(
    controlFrame: coreFrame(),
    focusedControlFrame: coreFrame(horizontal: '='),
    shellFrame: coreFrame(),
    focusedShellFrame: coreFrame(horizontal: '='),
    horizontalDivider: '-',
    verticalDivider: '|',
    focusMarker: focusMarker,
    radioSelected: '(*)',
    radioUnselected: '( )',
    checkboxChecked: '[x]',
    checkboxUnchecked: '[ ]',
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
    actionPrefix: actionPrefix,
    actionSuffix: actionSuffix,
    controlBorderArrangement: controlBorderArrangement,
  );
}

AsciiThemeProfile coreProfile({
  AsciiControlBorderArrangement controlBorderArrangement =
      AsciiControlBorderArrangement.fullBox,
  String focusMarker = '>',
  String actionPrefix = '[',
  String actionSuffix = ']',
}) {
  return AsciiThemeProfile(
    skin: coreSkin(
      controlBorderArrangement: controlBorderArrangement,
      focusMarker: focusMarker,
      actionPrefix: actionPrefix,
      actionSuffix: actionSuffix,
    ),
  );
}

String terminalLine(NoctermTester tester, int y, int width) {
  return tester.terminalState.getTextAt(0, y, length: width)!;
}

void main() {
  group('ASCII compatibility mode', () {
    test('no scope preserves Unicode input frames and shared chrome', () async {
      await testNocterm('ascii compatibility chrome', (tester) async {
        await tester.pumpComponent(
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextInput(label: 'name', initialValue: 'Ada', width: 16),
              FormAction(label: 'Save', onActivated: _noop),
            ],
          ),
        );

        final output = tester.terminalState.getText();
        expect(output, contains('> name'));
        expect(output, contains('┏'));
        expect(output, contains('┓'));
        expect(output, contains('┗'));
        expect(output, contains('┛'));
        expect(output, contains('[ Save ]'));
      });
    });

    test('no scope preserves generated help punctuation', () async {
      await testNocterm('ascii compatibility help', (tester) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: const [TextInput(label: 'name')],
          ),
        );

        await tester.sendKey(LogicalKey.f1);

        expect(tester.terminalState.containsText('name — text'), isTrue);
        expect(tester.terminalState.containsText('[ Close ]'), isTrue);
      });
    });
  });

  group('shared ASCII chrome', () {
    test('FieldShell focus markers and FormAction delimiters resolve from the skin', () async {
      await testNocterm('ascii shared chrome', (tester) async {
        var activated = false;
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: coreProfile(
              focusMarker: '!',
              actionPrefix: '<<',
              actionSuffix: '>>',
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FieldShell(
                  label: 'token',
                  focused: true,
                  child: Text('body'),
                ),
                FormAction(
                  label: 'Continue',
                  onActivated: () => activated = true,
                ),
              ],
            ),
          ),
        );

        expect(tester.terminalState.containsText('! token'), isTrue);
        expect(tester.terminalState.containsText('<< Continue >>'), isTrue);
        expect(tester.terminalState.containsText('[ Continue ]'), isFalse);

        await tester.sendEnter();
        expect(activated, isTrue);
      });
    });

    test(
      'generated help uses ASCII punctuation without rewriting labels',
      () async {
        await testNocterm('ascii generated help', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: coreProfile(actionPrefix: '<<', actionSuffix: '>>'),
              child: SingleForm(
                onSuccess: (_) => null,
                children: const [TextInput(label: 'name')],
              ),
            ),
          );

          await tester.sendKey(LogicalKey.f1);

          expect(tester.terminalState.containsText('name - text'), isTrue);
          expect(tester.terminalState.containsText('name — text'), isFalse);
          expect(tester.terminalState.containsText('<< Close >>'), isTrue);
        });
      },
    );
  });

  group('ASCII text-input frame', () {
    test('focused full boxes use width-filling focused frame glyphs', () async {
      await testNocterm('ascii focused full box', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: coreProfile(),
            child: const TextInput(
              label: 'name',
              initialValue: 'Ada',
              width: 16,
            ),
          ),
        );

        expect(terminalLine(tester, 2, 16), '+==============+');
        expect(terminalLine(tester, 4, 16), '+==============+');
        expect(tester.terminalState.containsText('Ada'), isTrue);
        expect(tester.terminalState.containsText('╭'), isFalse);
        expect(tester.terminalState.containsText('┏'), isFalse);
      });
    });

    test('unfocused full boxes use ordinary frame glyphs', () async {
      await testNocterm('ascii unfocused full box', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: coreProfile(),
            child: const TextInput(
              label: 'name',
              initialValue: 'Ada',
              width: 16,
              standaloneFocused: false,
            ),
          ),
        );

        expect(terminalLine(tester, 2, 16), '+--------------+');
        expect(terminalLine(tester, 4, 16), '+--------------+');
      });
    });

    test(
      'paired side rails render both rails without horizontal edges',
      () async {
        await testNocterm('ascii paired rails input', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: coreProfile(
                controlBorderArrangement:
                    AsciiControlBorderArrangement.pairedSideRails,
              ),
              child: const TextInput(
                label: 'name',
                initialValue: 'Ada',
                width: 16,
              ),
            ),
          );

          final row = terminalLine(tester, 2, 16);
          expect(row[0], '|');
          expect(row[15], '|');
          expect(row.substring(2, 5), 'Ada');
          expect(row.contains('+'), isFalse);
          expect(terminalLine(tester, 3, 16).trim(), equals(''));
        });
      },
    );

    test('left and right rails render only their selected sides', () async {
      for (final arrangement in [
        AsciiControlBorderArrangement.leftRail,
        AsciiControlBorderArrangement.rightRail,
      ]) {
        await testNocterm('ascii $arrangement input', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: coreProfile(controlBorderArrangement: arrangement),
              child: const TextInput(
                label: 'name',
                initialValue: 'Ada',
                width: 16,
              ),
            ),
          );

          final row = terminalLine(tester, 2, 16);
          if (arrangement == AsciiControlBorderArrangement.leftRail) {
            expect(row[0], '|');
            expect(row[15], isNot('|'));
          } else {
            expect(row[0], isNot('|'));
            expect(row[15], '|');
          }
          expect(row.contains('+'), isFalse);
        });
      }
    });

    test(
      'underline-only input renders a width-filling focused underline',
      () async {
        await testNocterm('ascii underline input', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: coreProfile(
                controlBorderArrangement:
                    AsciiControlBorderArrangement.underlineOnly,
              ),
              child: const TextInput(
                label: 'name',
                initialValue: 'Ada',
                width: 16,
              ),
            ),
          );

          expect(terminalLine(tester, 3, 16), '================');
          expect(tester.terminalState.containsText('╭'), isFalse);
        });
      },
    );

    test('controlled standalone input chrome is strict ASCII while Unicode user text survives', () async {
      await testNocterm('ascii strict chrome and user text', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: coreProfile(),
            child: const TextInput(
              label: 'name',
              initialValue: 'héllo 雪',
              width: 24,
            ),
          ),
        );

        expect(tester.terminalState.containsText('héllo 雪'), isTrue);

        final chromeOnly = tester.terminalState.getText().replaceAll(
          'héllo 雪',
          '',
        );
        for (final rune in chromeOnly.runes) {
          expect(
            rune,
            lessThanOrEqualTo(0x7f),
            reason: 'Noctua-owned chrome emitted a non-ASCII rune',
          );
        }
      });
    });

    test(
      'default password punctuation uses the skin while custom masks win',
      () async {
        await testNocterm('ascii password punctuation', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: coreProfile(),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PasswordInput(label: 'password', initialValue: 'secret'),
                  PasswordInput(
                    label: 'custom',
                    initialValue: 'secret',
                    obscuringCharacter: '•',
                  ),
                ],
              ),
            ),
          );

          expect(tester.terminalState.containsText('******'), isTrue);
          expect(tester.terminalState.containsText('••••••'), isTrue);
          expect(tester.terminalState.containsText('secret'), isFalse);
        });
      },
    );

    test('frame colors come from the ambient color theme', () async {
      await testNocterm('ascii frame ambient color', (tester) async {
        const accent = Color(0xabcdef);
        final ambient = TuiThemeData.dark.copyWith(primary: accent);
        await tester.pumpComponent(
          TuiTheme(
            data: ambient,
            child: AsciiThemeScope(
              profile: coreProfile(),
              child: const TextInput(
                label: 'name',
                initialValue: 'Ada',
                width: 16,
              ),
            ),
          ),
        );

        final textMatch = tester.terminalState.findText('Ada').first;
        final border = tester.terminalState.getCellAt(
          textMatch.x - 2,
          textMatch.y,
        )!;
        expect(border.char, '|');
        expect(border.style.color, accent);
      });
    });

    test('real editing, cursor movement, selection, focus, keys, and submission survive', () async {
      await testNocterm('ascii text field interaction proof', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: coreProfile(),
            child: SingleForm(
              onSuccess: (values) {
                submitted = values;
                return null;
              },
              children: const [TextInput(label: 'name', width: 16)],
            ),
          ),
        );

        expect(tester.terminalState.containsText('+${'=' * 14}+'), isTrue);

        await tester.enterText('abc');
        final state = tester.findState<TextInputState>();
        expect(state.text, 'abc');
        expect(state.controller.selection.extentOffset, 3);

        await tester.sendArrowLeft();
        expect(state.controller.selection.extentOffset, 2);
        expect(state.controller.selection.isCollapsed, isTrue);

        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.arrowLeft,
            modifiers: ModifierKeys(shift: true),
          ),
        );
        expect(state.controller.selection.isCollapsed, isFalse);
        expect(state.controller.selection.start, 1);
        expect(state.controller.selection.end, 2);

        await tester.enterText('Z');
        expect(state.text, 'aZc');
        expect(state.controller.selection.extentOffset, 2);

        await tester.sendBackspace();
        expect(state.text, 'ac');

        await tester.sendTab();
        expect(tester.terminalState.containsText('+${'-' * 14}+'), isTrue);
        await tester.sendEnter();

        expect(submitted, {'name': 'ac'});
      });
    });
  });
}

void _noop() {}
