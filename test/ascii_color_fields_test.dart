import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

String terminalLine(NoctermTester tester, int y, int width) {
  return tester.terminalState.getTextAt(0, y, length: width)!;
}

void expectStrictAsciiChrome(
  NoctermTester tester, {
  List<String> preservedUserText = const [],
}) {
  var chromeOnly = tester.terminalState.getText();
  for (final userText in preservedUserText) {
    chromeOnly = chromeOnly.replaceAll(userText, '');
  }
  for (final rune in chromeOnly.runes) {
    final isAllowed = rune == 0x0a || (rune >= 0x20 && rune <= 0x7e);
    expect(
      isAllowed,
      isTrue,
      reason:
          'Noctua-owned color chrome emitted non-printable-ASCII rune '
          'U+${rune.toRadixString(16).padLeft(4, '0')}',
    );
  }
}

bool hasCellBackground(NoctermTester tester, Color color) {
  final state = tester.terminalState;
  for (var y = 0; y < state.size.height; y++) {
    for (var x = 0; x < state.size.width; x++) {
      if (state.getCellAt(x, y)?.style.backgroundColor == color) {
        return true;
      }
    }
  }
  return false;
}

void main() {
  group('compatibility mode', () {
    test('no scope preserves Unicode color field chrome', () async {
      await testNocterm('color compatibility chrome', (tester) async {
        await tester.pumpComponent(
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ColorTextInput(label: 'accent', initialValue: 'not-a-color'),
              ColorPaletteInput(label: 'palette', columns: 2, width: 24),
            ],
          ),
        );

        final output = tester.terminalState.getText();
        expect(output, contains('■'));
        expect(output, contains('—'));
        expect(
          output.runes.any((rune) => rune > 0x7f),
          isTrue,
          reason: 'Unicode compatibility frame or marker glyphs must remain',
        );
      });
    });
  });

  group('universal ASCII skins', () {
    test(
      'ColorTextInput routes focused frames through representative skins',
      () async {
        final cases = [
          (
            'classic plus',
            AsciiThemePresets.classicPlus,
            '+${'=' * 18}+',
            '+${'=' * 18}+',
          ),
          (
            'soft slash',
            AsciiThemePresets.softSlash,
            '/${'=' * 18}\\',
            '\\${'=' * 18}/',
          ),
          (
            'caret gate',
            AsciiThemePresets.caretGate,
            '<${'=' * 18}>',
            '<${'=' * 18}>',
          ),
        ];

        for (final testCase in cases) {
          await testNocterm('ascii color text ${testCase.$1}', (tester) async {
            await tester.pumpComponent(
              AsciiThemeScope(
                profile: testCase.$2,
                child: const ColorTextInput(
                  label: 'accent',
                  initialValue: '#663399',
                  width: 20,
                ),
              ),
            );

            expect(terminalLine(tester, 1, 20), testCase.$3);
            expect(terminalLine(tester, 3, 20), testCase.$4);
            expect(tester.terminalState.containsText('╭'), isFalse);
            expect(tester.terminalState.containsText('┏'), isFalse);
          });
        }
      },
    );

    test(
      'underscore typeform renders an underline-only color text input',
      () async {
        await testNocterm('ascii underscore color text', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.underscoreTypeform,
              child: const ColorTextInput(
                label: 'accent',
                initialValue: '#663399',
                width: 20,
              ),
            ),
          );

          expect(terminalLine(tester, 2, 20), '_' * 20);
          expect(tester.terminalState.containsText('╭'), isFalse);
        });
      },
    );

    test('ColorPaletteInput uses strict skin frames, markers, dividers, and readouts', () async {
      await testNocterm('ascii palette foundational chrome', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.classicPlus,
            child: const ColorPaletteInput(
              label: 'palette',
              swatches: [
                ColorSwatch('one', RgbColor(1, 2, 3)),
                ColorSwatch('two', RgbColor(4, 5, 6)),
                ColorSwatch('three', RgbColor(7, 8, 9)),
                ColorSwatch('four', RgbColor(10, 11, 12)),
              ],
              columns: 2,
              width: 24,
            ),
          ),
        );

        expect(terminalLine(tester, 1, 24), '+${'=' * 22}+');
        expect(tester.terminalState.containsText('-' * 22), isTrue);
        expect(tester.terminalState.containsText('rgb=- alpha=-'), isTrue);
        expect(tester.terminalState.containsText('■'), isFalse);
        expect(tester.terminalState.containsText('•'), isFalse);
        expect(tester.terminalState.containsText('—'), isFalse);
        expectStrictAsciiChrome(tester);
      });
    });

    test(
      'ColorPaletteInput honors paired-rail and underline control arrangements',
      () async {
        const palette = ColorPaletteInput(
          label: 'palette',
          swatches: [
            ColorSwatch('one', RgbColor(1, 2, 3)),
            ColorSwatch('two', RgbColor(4, 5, 6)),
            ColorSwatch('three', RgbColor(7, 8, 9)),
            ColorSwatch('four', RgbColor(10, 11, 12)),
          ],
          columns: 2,
          width: 24,
        );

        await testNocterm('ascii pipe ledger palette', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.pipeLedger,
              child: palette,
            ),
          );

          final firstGridRow = terminalLine(tester, 1, 24);
          expect(firstGridRow[0], '|');
          expect(firstGridRow[23], '|');
          expect(firstGridRow.contains('+'), isFalse);
          expectStrictAsciiChrome(tester);
        });

        await testNocterm('ascii underscore palette', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.underscoreTypeform,
              child: palette,
            ),
          );

          expect(terminalLine(tester, 6, 24), '_' * 24);
          expectStrictAsciiChrome(tester);
        });
      },
    );
  });

  group('Swatchboard treatment', () {
    test(
      'strongly frames palette cells and routes the selected-swatch marker',
      () async {
        await testNocterm('ascii swatchboard palette', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemeProfile(
                skin: AsciiSkins.starConsole,
                componentTreatments: const [
                  AsciiComponentTreatment.swatchboard,
                ],
              ),
              child: const ColorPaletteInput(
                label: 'palette',
                initialValue: RgbColor(255, 0, 0),
                swatches: [
                  ColorSwatch('red', RgbColor(255, 0, 0)),
                  ColorSwatch('blue', RgbColor(0, 0, 255)),
                ],
                columns: 2,
                width: 32,
              ),
            ),
          );

          expect(tester.terminalState.containsText('[>**'), isTrue);
          await tester.sendArrowRight();
          expect(tester.terminalState.containsText('[**'), isTrue);
          expect(tester.terminalState.containsText('red'), isTrue);
          expect(tester.terminalState.containsText('blue'), isTrue);
          expect(tester.terminalState.containsText('■'), isFalse);
          expect(tester.terminalState.containsText('•'), isFalse);
          expectStrictAsciiChrome(tester);
        });
      },
    );

    test(
      'partially frames the ColorTextInput swatch preview only when selected',
      () async {
        Future<String> outputFor(AsciiThemeProfile profile) async {
          late String output;
          await testNocterm('ascii swatch preview', (tester) async {
            await tester.pumpComponent(
              AsciiThemeScope(
                profile: profile,
                child: const ColorTextInput(
                  label: 'accent',
                  initialValue: '#663399',
                ),
              ),
            );
            output = tester.terminalState.getText();
          });
          return output;
        }

        final baseline = await outputFor(AsciiThemePresets.classicPlus);
        final swatchboard = await outputFor(AsciiThemePresets.swatchboard);

        expect(baseline, isNot(contains('preview [')));
        expect(swatchboard, contains('preview [    ] #663399'));
      },
    );
  });

  group('interaction and compatibility regressions', () {
    test('editing, insertion, clear, palette navigation, answer types, and submission survive', () async {
      await testNocterm('ascii color interaction regression', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.classicPlus,
            child: SingleForm(
              onSubmit: (values) => submitted = values,
              children: const [
                ColorTextInput(label: 'color text', initialValue: 'red'),
                ColorPaletteInput(label: 'palette'),
              ],
            ),
          ),
        );

        await tester.enterText('ish');
        final textState = tester.findState<ColorTextInputState>();
        expect(textState.readValue(), 'redish');

        await tester.sendArrowLeft();
        await tester.enterText('Z');
        expect(textState.readValue(), 'redisZh');

        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.keyU,
            modifiers: ModifierKeys(ctrl: true),
          ),
        );
        expect(textState.readValue(), '');
        expect(tester.terminalState.containsText('rgb=- alpha=-'), isTrue);

        await tester.enterText('red');
        await tester.sendTab();
        final paletteState = tester.findState<ColorPaletteInputState>();
        await tester.sendArrowDown();
        expect(paletteState.highlightedIndex, 3);
        await tester.sendEnter();
        expect(paletteState.readValue(), const RgbColor(0, 128, 0));

        await tester.sendTab();
        await tester.sendEnter();
        expect(submitted, isNotNull);
        expect(submitted!['color text'], 'red');
        expect(submitted!['palette'], const RgbColor(0, 128, 0));
      });
    });

    test(
      'mouse positioning inside the ASCII text frame keeps its contract',
      () async {
        await testNocterm('ascii color mouse regression', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: const ColorTextInput(label: 'accent', initialValue: 'abc'),
            ),
          );

          final match = tester.terminalState.findText('abc').first;
          await tester.tap(match.x + 1, match.y);
          final state = tester.findState<ColorTextInputState>();
          expect(state.text, 'abc');

          await tester.enterText('Z');
          expect(state.text, 'aZbc');
        });
      },
    );
  });

  group('strict ASCII and independence', () {
    test(
      'controlled chrome is strict ASCII while Unicode user text survives',
      () async {
        await testNocterm('ascii color strict chrome and user text', (
          tester,
        ) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.swatchboard,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ColorTextInput(
                    label: 'couleur café',
                    initialValue: '#663399',
                  ),
                  ColorPaletteInput(
                    label: 'palette 雪',
                    swatches: [
                      ColorSwatch('bleu 雪', RgbColor(0, 0, 255)),
                      ColorSwatch('rouge', RgbColor(255, 0, 0)),
                    ],
                    columns: 1,
                    width: 28,
                  ),
                ],
              ),
            ),
          );

          const preserved = ['couleur café', 'palette 雪', 'bleu 雪'];
          for (final userText in preserved) {
            expect(tester.terminalState.containsText(userText), isTrue);
          }
          expectStrictAsciiChrome(tester, preservedUserText: preserved);
        });
      },
    );

    test(
      'glyph output is ambient-color independent and swatches keep user colors',
      () async {
        const swatchColor = RgbColor(12, 34, 56);
        final terminalSwatchColor = Color.fromARGB(255, 12, 34, 56);
        final outputs = <String>[];

        for (final ambient in [
          TuiThemeData.dark.copyWith(primary: const Color(0xff0000)),
          TuiThemeData.light.copyWith(primary: const Color(0x0000ff)),
        ]) {
          await testNocterm('ascii color ambient independence', (tester) async {
            await tester.pumpComponent(
              TuiTheme(
                data: ambient,
                child: AsciiThemeScope(
                  profile: AsciiThemePresets.classicPlus,
                  child: const ColorPaletteInput(
                    label: 'palette',
                    swatches: [ColorSwatch('sentinel', swatchColor)],
                    columns: 1,
                    width: 24,
                  ),
                ),
              ),
            );

            outputs.add(tester.terminalState.getText());
            expect(
              hasCellBackground(tester, terminalSwatchColor),
              isTrue,
              reason: 'the user-selected swatch color must remain visible',
            );
            final frameCell = tester.terminalState.getCellAt(0, 1)!;
            expect(frameCell.style.color, ambient.primary);
          });
        }

        expect(outputs, hasLength(2));
        expect(outputs[0], outputs[1]);
      },
    );
  });
}
