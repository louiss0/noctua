import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

void main() {
  test('rgb color serializes canonical lowercase hex and preserves alpha', () {
    expect(const RgbColor(102, 51, 153).toHex(), '#663399');
    expect(const RgbColor(102, 51, 153, alpha: 128).toHex(), '#66339980');
    expect(const RgbColor(102, 51, 153).toString(), '#663399');
  });

  test('rgb color parses hex and named colors case-insensitively', () {
    expect(RgbColor.tryParse('#639'), const RgbColor(102, 51, 153));
    expect(
      RgbColor.tryParse(' #6398 '),
      const RgbColor(102, 51, 153, alpha: 136),
    );
    expect(RgbColor.tryParse('#663399'), const RgbColor(102, 51, 153));
    expect(RgbColor.tryParse('REBECCAPURPLE'), const RgbColor(102, 51, 153));
    expect(RgbColor.tryParse('not-a-color'), isNull);
  });

  test('rgb color parses rgb and rgba functions with alpha preserved', () {
    expect(
      RgbColor.tryParse('rgb(102, 51, 153)'),
      const RgbColor(102, 51, 153),
    );
    expect(
      RgbColor.tryParse('RGBA(102,51,153,0.5)'),
      const RgbColor(102, 51, 153, alpha: 128),
    );
    expect(
      RgbColor.tryParse('rgba(102,51,153,50%)'),
      const RgbColor(102, 51, 153, alpha: 128),
    );
    expect(RgbColor.tryParse('rgb(256,0,0)'), isNull);
  });

  test('rgb color parses hsl and hsla with deterministic rounding', () {
    expect(
      RgbColor.tryParse('hsl(270, 50%, 40%)'),
      const RgbColor(102, 51, 153),
    );
    expect(
      RgbColor.tryParse('hsla(270,50%,40%,0.5)'),
      const RgbColor(102, 51, 153, alpha: 128),
    );
    expect(RgbColor.tryParse('hsl(270,50,40%)'), isNull);
  });

  test(
    'color palette navigates a grid and emits the typed canonical color',
    () async {
      const swatches = [
        ColorSwatch('one', RgbColor(1, 2, 3)),
        ColorSwatch('two', RgbColor(4, 5, 6)),
        ColorSwatch('three', RgbColor(7, 8, 9)),
        ColorSwatch('four', RgbColor(10, 11, 12)),
      ];

      await testNocterm('color palette', (tester) async {
        await tester.pumpComponent(
          const ColorPaletteField(
            label: 'theme color',
            initialValue: RgbColor(1, 2, 3),
            swatches: swatches,
            columns: 2,
          ),
        );

        final state = tester.findState<ColorPaletteFieldState>();
        expect(state.readValue(), const RgbColor(1, 2, 3));
        expect(state.highlightedIndex, 0);
        expect(tester.terminalState.containsText('theme color'), isTrue);
        expect(tester.terminalState.containsText('one'), isTrue);
        expect(tester.terminalState.containsText('#010203'), isTrue);

        await tester.sendArrowDown();
        await tester.sendArrowRight();
        expect(state.highlightedIndex, 3);
        await tester.sendEnter();

        expect(state.readValue(), const RgbColor(10, 11, 12));
        expect(tester.terminalState.containsText('#0a0b0c'), isTrue);
        expect(tester.terminalState.containsText('rgb=10,11,12'), isTrue);
        expect(tester.terminalState.containsText('alpha=none'), isTrue);
      });
    },
  );
}
