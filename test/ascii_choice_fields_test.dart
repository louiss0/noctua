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
            child: RadioList<String>(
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

    test(
      'classic plus skins compact single-select punctuation markers and frame',
      () async {
        await testNocterm('ascii compact single classic plus', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: CompactSingleSelect<String>(
                label: 'contact',
                options: asciiContactOptions,
              ),
            ),
          );

          expect(tester.terminalState.containsText('Select... v'), isTrue);
          expect(tester.terminalState.containsText('Select…'), isFalse);
          expect(tester.terminalState.containsText('+'), isTrue);

          await tester.sendEnter();
          expect(tester.terminalState.containsText('Select... ^'), isTrue);
          expect(tester.terminalState.containsText('( ) Email'), isTrue);
          expect(tester.terminalState.containsText('○'), isFalse);

          await tester.sendEnter();
          expect(tester.terminalState.containsText('Email v'), isTrue);
        });
      },
    );

    test(
      'star console routes checkbox-group markers through the skin',
      () async {
        await testNocterm('ascii checkbox group star console', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.starConsole,
              child: CheckboxGroup<String>(
                label: 'contact',
                options: asciiContactOptions,
                initialValues: const ['email'],
              ),
            ),
          );

          expect(tester.terminalState.containsText('[*] Email'), isTrue);
          expect(tester.terminalState.containsText('[x] Email'), isFalse);
          expect(tester.terminalState.containsText('[ ] Phone'), isTrue);
          final frameLine = tester.terminalState.getTextAt(0, 1, length: 40)!;
          expect(frameLine, startsWith('*'));
          expect(frameLine, contains('='));
        });
      },
    );

    test(
      'classic plus skins compact multi-select punctuation markers and frame',
      () async {
        await testNocterm('ascii compact multi classic plus', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: CompactMultiSelect<String>(
                label: 'contact',
                options: asciiContactOptions,
              ),
            ),
          );

          expect(tester.terminalState.containsText('Select... v'), isTrue);
          expect(tester.terminalState.containsText('Select…'), isFalse);
          expect(tester.terminalState.containsText('+'), isTrue);

          await tester.sendEnter();
          expect(tester.terminalState.containsText('Select... ^'), isTrue);
          expect(tester.terminalState.containsText('[ ] Email'), isTrue);
          expect(
            tester.terminalState.containsText('Enter=done Escape=cancel'),
            isTrue,
          );

          await tester.sendKey(LogicalKey.space);
          await tester.sendEnter();
          expect(tester.terminalState.containsText('Email v'), isTrue);
        });
      },
    );

    test(
      'strict ASCII uses ASCII description separators but preserves user text',
      () async {
        await testNocterm('ascii choice punctuation ownership', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RadioList<String>(
                    label: 'contact',
                    options: const [
                      ChoiceOption(
                        value: 'email',
                        label: 'Email',
                        description: 'Fastest response',
                      ),
                      ChoiceOption(value: 'unicode', label: 'café ☕'),
                    ],
                  ),
                  CompactSingleSelect<String>(
                    label: 'unicode placeholder',
                    placeholder: 'Choisissez…',
                    options: asciiContactOptions,
                  ),
                ],
              ),
            ),
          );

          expect(
            tester.terminalState.containsText('Email - Fastest response'),
            isTrue,
          );
          expect(
            tester.terminalState.containsText('Email — Fastest response'),
            isFalse,
          );
          expect(tester.terminalState.containsText('café ☕'), isTrue);
          expect(tester.terminalState.containsText('Choisissez… v'), isTrue);
        });
      },
    );
  });

  group('Radio Dial', () {
    test('horizontal radio renders a tuner that follows the highlight without committing', () async {
      await testNocterm('ascii radio dial horizontal', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.radioDial,
            child: RadioList<String>(
              label: 'contact',
              options: asciiContactOptions,
              initialValue: 'email',
              horizontal: true,
            ),
          ),
        );

        String line(int y) => tester.terminalState.getTextAt(0, y, length: 80)!;
        expect(line(2), contains('(*) Email'));
        expect(line(2), contains('( ) Phone'));
        expect(line(3), contains('^'));
        final firstTunerX = line(3).indexOf('^');
        expect(firstTunerX, greaterThanOrEqualTo(0));

        final state = tester.findState<RadioListState<String>>();
        await tester.sendArrowRight();
        expect(state.highlightedIndex, 1);
        expect(state.value, 'email');
        final secondTunerX = line(3).indexOf('^');
        expect(secondTunerX, greaterThan(firstTunerX));

        await tester.sendEnter();
        expect(state.value, 'phone');
        expect(line(2), contains('(*) Phone'));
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
                  RadioList<String>(
                    label: 'contact',
                    options: asciiContactOptions,
                    initialValue: 'email',
                  ),
                  CheckboxGroup<String>(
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

    test(
      'compact single-select uses only a restrained selected-dial marker',
      () async {
        await testNocterm('ascii radio dial compact partial', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.radioDial,
              child: CompactSingleSelect<String>(
                label: 'contact',
                options: asciiContactOptions,
                initialValue: 'email',
              ),
            ),
          );

          expect(tester.terminalState.containsText('(*) Email v'), isTrue);
          expect(tester.terminalState.containsText('^'), isFalse);

          await tester.sendEnter();
          expect(tester.terminalState.containsText('(*) Email ^'), isTrue);
          expect(tester.terminalState.containsText('( ) Phone'), isTrue);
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
            child: CheckboxGroup<String>(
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

        final state = tester.findState<CheckboxGroupState<String>>();
        await tester.sendArrowDown();
        expect(state.highlightedIndex, 1);
        await tester.sendKey(LogicalKey.space);
        expect(state.values, ['read', 'write']);
      });
    });

    test('compact multi-select uses the matrix only in its expanded option surface', () async {
      await testNocterm('ascii checkbox matrix compact multi', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.checkboxMatrix,
            child: CompactMultiSelect<String>(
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

        expect(tester.terminalState.containsText('Select... v'), isTrue);
        expect(tester.terminalState.containsText('[ ] execute'), isFalse);

        await tester.sendEnter();
        String line(int y) => tester.terminalState.getTextAt(0, y, length: 80)!;
        final matrixRow = List.generate(
          24,
          line,
        ).firstWhere((value) => value.contains('[ ] read'));
        expect(matrixRow, contains('[ ] execute'));

        final state = tester.findState<CompactMultiSelectState<String>>();
        await tester.sendArrowDown();
        await tester.sendKey(LogicalKey.space);
        await tester.sendArrowDown();
        await tester.sendKey(LogicalKey.space);
        await tester.sendEnter();
        expect(state.values, ['write', 'execute']);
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
            child: CheckboxGroup<String>(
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

    test('cockpit checklist owns grouped boolean state rows inside a checkbox group', () async {
      await testNocterm('ascii cockpit grouped rows', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.cockpitChecklist,
            child: CheckboxGroup<String>(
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
    });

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
            child: CheckboxGroup<String>(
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
              child: CheckboxGroup<String>(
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

  group('compatibility and strict output', () {
    test(
      'no scope preserves Unicode compatibility rendering exactly',
      () async {
        await testNocterm('ascii choice compatibility', (tester) async {
          await tester.pumpComponent(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RadioList<String>(
                  label: 'contact',
                  initialValue: 'email',
                  options: const [
                    ChoiceOption(
                      value: 'email',
                      label: 'Email',
                      description: 'Fastest response',
                    ),
                    ChoiceOption(value: 'phone', label: 'Phone'),
                  ],
                ),
                CompactSingleSelect<String>(
                  label: 'license',
                  options: asciiContactOptions,
                ),
              ],
            ),
          );

          expect(
            tester.terminalState.containsText('(•) Email — Fastest response'),
            isTrue,
          );
          expect(tester.terminalState.containsText('Select… v'), isTrue);
          expect(tester.terminalState.containsText('(*) Email'), isFalse);
          expect(tester.terminalState.containsText('+'), isFalse);
        });
      },
    );

    test('compact summaries remain strict ASCII when narrow terminals clip them', () async {
      await testNocterm(
        'ascii choice narrow clipping',
        size: const Size(20, 12),
        (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: CompactSingleSelect<String>(
                label: 'license',
                initialValue: 'long',
                options: const [
                  ChoiceOption(
                    value: 'long',
                    label: 'A very long ASCII option label',
                  ),
                ],
              ),
            ),
          );

          for (final rune in tester.terminalState.getText().runes) {
            expect(
              rune,
              lessThanOrEqualTo(0x7e),
              reason:
                  'narrow ASCII compact select emitted U+${rune.toRadixString(16)}',
            );
          }
        },
      );
    });

    test('controlled choice chrome is strict ASCII across skins and treatments', () async {
      await testNocterm('ascii choice strict output', size: const Size(100, 40), (
        tester,
      ) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemeProfile(
              skin: AsciiSkins.classicPlus,
              componentTreatments: const [
                AsciiComponentTreatment.radioDial,
                AsciiComponentTreatment.checkboxMatrix,
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RadioList<String>(
                  label: 'contact',
                  options: asciiContactOptions,
                  initialValue: 'email',
                  horizontal: true,
                ),
                CheckboxGroup<String>(
                  label: 'permissions',
                  initialValues: const ['read'],
                  options: const [
                    ChoiceOption(value: 'read', label: 'read'),
                    ChoiceOption(value: 'write', label: 'write'),
                    ChoiceOption(value: 'execute', label: 'execute'),
                    ChoiceOption(value: 'audit', label: 'audit'),
                  ],
                ),
                CompactSingleSelect<String>(
                  label: 'license',
                  options: asciiContactOptions,
                ),
                CompactMultiSelect<String>(
                  label: 'tags',
                  options: asciiContactOptions,
                ),
              ],
            ),
          ),
        );

        final output = tester.terminalState.getText();
        expect(output, contains('Select...'));
        for (final rune in output.runes) {
          expect(
            rune,
            lessThanOrEqualTo(0x7e),
            reason:
                'strict ASCII choice chrome emitted U+${rune.toRadixString(16)}',
          );
        }
      });
    });
  });

  group('ASCII interaction regression', () {
    test('selection order, limits, commit and cancel behavior, focus, keys, and submission survive', () async {
      await testNocterm(
        'ascii choice interaction regression',
        size: const Size(100, 50),
        (tester) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: SingleForm(
                onSubmit: (values) => submitted = values,
                children: [
                  RadioList<String>(
                    label: 'contact',
                    options: asciiContactOptions,
                    horizontal: true,
                  ),
                  CheckboxGroup<String>(
                    label: 'topics',
                    options: asciiTopicOptions,
                    maxSelections: 1,
                  ),
                  CompactSingleSelect<String>(
                    label: 'license',
                    options: asciiContactOptions,
                  ),
                  CompactMultiSelect<String>(
                    label: 'tags',
                    options: asciiTopicOptions,
                  ),
                ],
              ),
            ),
          );

          final radio = tester.findState<RadioListState<String>>();
          final checkbox = tester.findState<CheckboxGroupState<String>>();
          final single = tester.findState<CompactSingleSelectState<String>>();
          final multi = tester.findState<CompactMultiSelectState<String>>();

          await tester.sendArrowRight();
          expect(radio.value, isNull);
          await tester.sendEnter();
          expect(radio.value, 'phone');

          await tester.sendTab();
          await tester.sendKey(LogicalKey.space);
          expect(checkbox.values, ['forms']);
          await tester.sendArrowDown();
          await tester.sendKey(LogicalKey.space);
          expect(checkbox.values, ['forms']);
          expect(
            tester.terminalState.containsText('At most 1 selection'),
            isTrue,
          );
          await sendCtrlU(tester);
          expect(checkbox.values, isNull);
          await tester.sendKey(LogicalKey.space);
          expect(checkbox.values, ['validation']);

          await tester.sendTab();
          await tester.sendEnter();
          await tester.sendArrowDown();
          await tester.sendEscape();
          expect(single.isExpanded, isFalse);
          expect(single.value, isNull);
          await tester.sendEnter();
          await tester.sendArrowDown();
          await tester.sendEnter();
          expect(single.value, 'phone');

          await tester.sendTab();
          await tester.sendEnter();
          await tester.sendArrowDown();
          await tester.sendKey(LogicalKey.space);
          await tester.sendEscape();
          expect(multi.values, isNull);
          await tester.sendEnter();
          await tester.sendArrowDown();
          await tester.sendKey(LogicalKey.space);
          await tester.sendArrowDown();
          await tester.sendKey(LogicalKey.space);
          await tester.sendEnter();
          expect(multi.values, ['validation', 'theming']);

          await tester.sendTab();
          expect(tester.terminalState.containsText('[ Submit ]'), isTrue);
          await tester.sendEnter();

          expect(submitted, {
            'contact': 'phone',
            'topics': ['validation'],
            'license': 'phone',
            'tags': ['validation', 'theming'],
          });
        },
      );
    });
  });
}
