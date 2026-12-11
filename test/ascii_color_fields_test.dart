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
  group('compatibility mode', () {});

  group('universal ASCII skins', () {
    test('ColorPaletteField uses strict skin frames, markers, dividers, and readouts', () async {
      await testNocterm('ascii palette foundational chrome', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.classicPlus,
            child: const ColorPaletteField(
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

        expect(terminalLine(tester, 2, 24), '+${'=' * 22}+');
        expect(tester.terminalState.containsText('-' * 22), isTrue);
        expect(tester.terminalState.containsText('rgb=- alpha=-'), isTrue);
        expect(tester.terminalState.containsText('■'), isFalse);
        expect(tester.terminalState.containsText('•'), isFalse);
        expect(tester.terminalState.containsText('—'), isFalse);
        expectStrictAsciiChrome(tester);
      });
    });

    test(
      'ColorPaletteField honors paired-rail and underline control arrangements',
      () async {
        const palette = ColorPaletteField(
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

          final firstGridRow = terminalLine(tester, 2, 24);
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

          expect(terminalLine(tester, 7, 24), '_' * 24);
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
              child: const ColorPaletteField(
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
  });

  group('interaction and compatibility regressions', () {});

  group('strict ASCII and independence', () {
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
                  child: const ColorPaletteField(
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
            final frameCell = tester.terminalState.getCellAt(0, 2)!;
            expect(frameCell.style.color, ambient.primary);
          });
        }

        expect(outputs, hasLength(2));
        expect(outputs[0], outputs[1]);
      },
    );
  });
}
