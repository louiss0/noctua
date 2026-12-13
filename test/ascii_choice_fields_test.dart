import 'package:nocterm/nocterm.dart' hide isEmpty;
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

const asciiContactOptions = [
  ChoiceOption<String>(value: 'email', label: 'Email'),
  ChoiceOption<String>(value: 'phone', label: 'Phone'),
  ChoiceOption<String>(value: 'letter', label: 'Letter'),
];

const asciiTopicOptions = [
  ChoiceOption<String>(value: 'forms', label: 'Forms'),
  ChoiceOption<String>(value: 'validation', label: 'Validation'),
  ChoiceOption<String>(value: 'theming', label: 'Theming'),
];

Future<void> sendCtrlU(NoctermTester tester) {
  return tester.sendKeyEvent(
    const KeyboardEvent(
      logicalKey: LogicalKey.keyU,
      modifiers: ModifierKeys(ctrl: true),
    ),
  );
}

void main() {
  group('universal ASCII skins', () {
    test('classic plus skins radio markers and control frame', () async {
      await testNocterm('ascii radio classic plus', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.classicPlus,
            child: Select<String>(
              label: 'contact',
              options: asciiContactOptions,
              initialValue: 'email',
            ),
          ),
        );

        expect(tester.terminalState.containsText('(*) Email'), isTrue);
        expect(tester.terminalState.containsText('( ) Phone'), isTrue);
        expect(tester.terminalState.containsText('(•)'), isFalse);
        expect(tester.terminalState.containsText('+'), isTrue);
        expect(tester.terminalState.containsText('|'), isTrue);
      });
    });

    test('star console routes multi-select markers through the skin', () async {
      await testNocterm('ascii multi-select star console', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.starConsole,
            child: MultiSelect<String>(
              label: 'contact',
              options: asciiContactOptions,
              initialValues: const ['email'],
            ),
          ),
        );

        expect(tester.terminalState.containsText('[*] Email'), isTrue);
        expect(tester.terminalState.containsText('[x] Email'), isFalse);
        expect(tester.terminalState.containsText('[ ] Phone'), isTrue);
        final frameLine = tester.terminalState.getTextAt(0, 2, length: 40)!;
        expect(frameLine, startsWith('*'));
        expect(frameLine, contains('='));
      });
    });
  });

  group('Radio Dial', () {
    test('horizontal radio renders a tuner that follows the highlight without committing', () async {
      await testNocterm('ascii radio dial horizontal', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.radioDial,
            child: Select<String>(
              label: 'contact',
              options: asciiContactOptions,
              initialValue: 'email',
              horizontal: true,
            ),
          ),
        );

        String line(int y) => tester.terminalState.getTextAt(0, y, length: 80)!;
        expect(line(3), contains('(*) Email'));
        expect(line(3), contains('( ) Phone'));
        expect(line(4), contains('^'));
        final firstTunerX = line(4).indexOf('^');
        expect(firstTunerX, greaterThanOrEqualTo(0));

        final state = tester.findState<SelectState<String>>();
        await tester.sendArrowRight();
        expect(state.highlightedIndex, 1);
        expect(state.value, 'email');
        final secondTunerX = line(4).indexOf('^');
        expect(secondTunerX, greaterThan(firstTunerX));

        await tester.sendEnter();
        expect(state.value, 'phone');
        expect(line(3), contains('(*) Phone'));
      });
    });

    test(
      'vertical radio and checkbox controls fall back without dial chrome',
      () async {
        await testNocterm('ascii radio dial fallback', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.radioDial,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Select<String>(
                    label: 'contact',
                    options: asciiContactOptions,
                    initialValue: 'email',
                  ),
                  MultiSelect<String>(
                    label: 'topics',
                    options: asciiContactOptions,
                    initialValues: const ['email'],
                  ),
                ],
              ),
            ),
          );

          expect(tester.terminalState.containsText('(*) Email'), isTrue);
          expect(tester.terminalState.containsText('[x] Email'), isTrue);
          expect(tester.terminalState.containsText('^'), isFalse);
        });
      },
    );
  });

  group('Checkbox Matrix', () {
    test('arranges suitable flat checkbox options column-major without radio semantics', () async {
      await testNocterm('ascii checkbox matrix group', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.checkboxMatrix,
            child: MultiSelect<String>(
              label: 'permissions',
              initialValues: const ['read'],
              options: const [
                ChoiceOption(value: 'read', label: 'read'),
                ChoiceOption(value: 'write', label: 'write'),
                ChoiceOption(value: 'execute', label: 'execute'),
                ChoiceOption(value: 'audit', label: 'audit'),
              ],
            ),
          ),
        );

        String line(int y) => tester.terminalState.getTextAt(0, y, length: 80)!;
        final matrixRow = List.generate(
          24,
          line,
        ).firstWhere((value) => value.contains('[x] read'));
        expect(matrixRow, contains('[ ] execute'));
        expect(matrixRow, isNot(contains('[ ] write')));
        expect(tester.terminalState.containsText('(*)'), isFalse);
        expect(tester.terminalState.containsText('+'), isTrue);
        expect(tester.terminalState.containsText('|'), isTrue);

        final state = tester.findState<MultiSelectState<String>>();
        await tester.sendArrowDown();
        expect(state.highlightedIndex, 1);
        await tester.sendKey(LogicalKey.space);
        expect(state.values, ['read', 'write']);
      });
    });

    test('matrix intersections use ASCII tee junctions rather than corner glyphs', () async {
      await testNocterm('ascii checkbox matrix tee junctions', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemeProfile(
              skin: AsciiSkins.softSlash,
              componentTreatments: const [
                AsciiComponentTreatment.checkboxMatrix,
              ],
            ),
            child: MultiSelect<String>(
              label: 'permissions',
              options: const [
                ChoiceOption(value: 'read', label: 'read'),
                ChoiceOption(value: 'write', label: 'write'),
                ChoiceOption(value: 'execute', label: 'execute'),
                ChoiceOption(value: 'audit', label: 'audit'),
              ],
            ),
          ),
        );

        String line(int y) => tester.terminalState.getTextAt(0, y, length: 80)!;
        final lines = List.generate(24, line);
        // Soft Slash frame corners are slash-shaped, but internal grid
        // intersections are tee junctions: they must not reuse corner glyphs.
        final middleRules = lines
            .where((value) => RegExp(r'\+-{2,}(?:\+-{2,})+\+').hasMatch(value))
            .toList();
        expect(
          middleRules,
          isNot(equals(<String>[])),
          reason:
              'expected an interior grid rule composed of tee junctions: $lines',
        );
        for (final rule in middleRules) {
          expect(rule, isNot(contains('/')));
          expect(rule, isNot(contains('\\')));
        }
        // The top rule keeps the skin's slash corners at its endpoints while
        // internal intersections remain printable-ASCII tees.
        final topRule = lines.firstWhere(
          (value) => RegExp(r'/-{2,}\+').hasMatch(value),
        );
        expect(topRule, contains('\\'));
      });
    });

    test(
      'cockpit checklist owns grouped boolean state rows inside a multi-select',
      () async {
        await testNocterm('ascii cockpit grouped rows', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.cockpitChecklist,
              child: MultiSelect<String>(
                label: 'channels',
                initialValues: const ['email'],
                options: const [
                  ChoiceOption(value: 'email', label: 'Email'),
                  ChoiceOption(value: 'slack', label: 'Slack'),
                ],
              ),
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('[x] Email [ON]'));
          expect(output, contains('[ ] Slack [off]'));
        });
      },
    );

    test('cockpit state rows compose with matrix-owned arrangement', () async {
      await testNocterm('ascii cockpit matrix composition', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemeProfile(
              skin: AsciiSkins.classicPlus,
              componentTreatments: const [
                AsciiComponentTreatment.checkboxMatrix,
                AsciiComponentTreatment.cockpitChecklist,
              ],
            ),
            child: MultiSelect<String>(
              label: 'permissions',
              initialValues: const ['read'],
              options: const [
                ChoiceOption(value: 'read', label: 'read'),
                ChoiceOption(value: 'write', label: 'write'),
                ChoiceOption(value: 'execute', label: 'execute'),
                ChoiceOption(value: 'audit', label: 'audit'),
              ],
            ),
          ),
        );

        // Checkbox Matrix owns the arrangement while Cockpit Checklist owns
        // the boolean state rows inside the cells.
        final output = tester.terminalState.getText();
        expect(output, contains('[x] read [ON]'));
        expect(output, contains('[ ] write [off]'));
      });
    });

    test('unsupported matrix arrangements degrade to neutral rows', () async {
      await testNocterm(
        'ascii checkbox matrix fallback',
        size: const Size(24, 24),
        (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.checkboxMatrix,
              child: MultiSelect<String>(
                label: 'permissions',
                options: const [
                  ChoiceOption(value: 'read', label: 'read'),
                  ChoiceOption(value: 'write', label: 'write'),
                  ChoiceOption(value: 'execute', label: 'execute'),
                  ChoiceOption(value: 'audit', label: 'audit'),
                ],
              ),
            ),
          );

          String line(int y) =>
              tester.terminalState.getTextAt(0, y, length: 24)!;
          final readRow = List.generate(
            24,
            line,
          ).firstWhere((value) => value.contains('[ ] read'));
          expect(readRow, isNot(contains('[ ] execute')));
        },
      );
    });
  });

  group('choice marker styles', () {
    test(
      'non-skin marker styles remain strict ASCII under an ASCII theme',
      () async {
        await testNocterm('ascii choice marker styles', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Select<String>(
                    label: 'bullet',
                    options: asciiContactOptions,
                    initialValue: 'email',
                    markerStyle: ChoiceMarkerStyle.bullet,
                  ),
                  Select<String>(
                    label: 'arrow',
                    options: asciiContactOptions,
                    initialValue: 'email',
                    markerStyle: ChoiceMarkerStyle.arrow,
                  ),
                  Select<String>(
                    label: 'star',
                    options: asciiContactOptions,
                    initialValue: 'email',
                    markerStyle: ChoiceMarkerStyle.star,
                  ),
                ],
              ),
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('[o] Email'));
          expect(output, contains('[>] Email'));
          expect(output, contains('[*] Email'));
          expect(output, isNot(contains('●')));
          expect(output, isNot(contains('▶')));
          expect(output, isNot(contains('★')));
          for (final rune in output.runes) {
            expect(rune, lessThanOrEqualTo(0x7f));
          }
        });
      },
    );
  });

  group('compatibility and strict output', () {});

  group('ASCII interaction regression', () {});
}
