import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

void main() {
  group('ASCII numeric fields', () {
    test('Classic Plus stepper uses skin stepper delimiters', () async {
      await testNocterm('ascii classic plus stepper', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.classicPlus,
            child: const IntegerField(label: 'volume', initialValue: 5),
          ),
        );

        expect(tester.terminalState.containsText('[-] 5 [+]'), isTrue);
        expect(tester.terminalState.containsText('< 5 >'), isFalse);
      });
    });

    test(
      'Bracket Engine decimal stepper uses representative skin delimiters',
      () async {
        await testNocterm('ascii bracket engine decimal stepper', (
          tester,
        ) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.bracketEngine,
              child: const DecimalField(
                label: 'ratio',
                initialValue: 2.5,
                step: 0.5,
              ),
            ),
          );

          expect(tester.terminalState.containsText('[[-]] 2.5 [[+]]'), isTrue);
          expect(tester.terminalState.containsText('< 2.5 >'), isFalse);
        });
      },
    );

    test(
      'Star Console integer range uses skin fill, empty, and track delimiters',
      () async {
        await testNocterm('ascii star console integer range', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.starConsole,
              child: const IntegerField(
                label: 'volume',
                initialValue: 50,
                trackWidth: 10,
              ),
            ),
          );

          expect(tester.terminalState.containsText('[*****|-|--] 50'), isTrue);
          expect(tester.terminalState.containsText('[-----#----] 50'), isFalse);
        });
      },
    );

    test(
      'Pipe Ledger decimal range uses representative track delimiters',
      () async {
        await testNocterm('ascii pipe ledger decimal range', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.pipeLedger,
              child: const DecimalField(
                label: 'opacity',
                minimum: 0,
                maximum: 1,
                step: 0.1,
                initialValue: 0.5,
                trackWidth: 10,
              ),
            ),
          );

          expect(tester.terminalState.containsText('|=====|-|--| 0.5'), isTrue);
          expect(
            tester.terminalState.containsText('[-----#----] 0.5'),
            isFalse,
          );
        });
      },
    );

    test(
      'Gauge Cluster bounded stepper renders a gauge between step controls',
      () async {
        await testNocterm('ascii gauge cluster stepper', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.gaugeCluster,
              child: const IntegerField(
                label: 'volume',
                minimum: 0,
                maximum: 100,
                initialValue: 50,
              ),
            ),
          );

          expect(
            tester.terminalState.containsText('[-] [=====|-|--] 50 [+]'),
            isTrue,
          );
        });
      },
    );

    test(
      'Gauge Cluster decimal stepper uses the same bounded gauge treatment',
      () async {
        await testNocterm('ascii gauge cluster decimal stepper', (
          tester,
        ) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.gaugeCluster,
              child: const DecimalField(
                label: 'opacity',
                minimum: 0,
                maximum: 1,
                step: 0.1,
                initialValue: 0.5,
              ),
            ),
          );

          expect(
            tester.terminalState.containsText('[-] [=====|-|--] 0.5 [+]'),
            isTrue,
          );
        });
      },
    );

    test(
      'Gauge Cluster range renders fill, knob, empty track, and readout',
      () async {
        await testNocterm('ascii gauge cluster range', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.gaugeCluster,
              child: const DecimalField(
                label: 'tolerance',
                minimum: 0,
                maximum: 1,
                step: 0.1,
                initialValue: 0.6,
                trackWidth: 10,
              ),
            ),
          );

          expect(tester.terminalState.containsText('[=====o-|--] 0.6'), isTrue);
          expect(
            tester.terminalState.containsText('[======----] 0.6'),
            isFalse,
          );
        });
      },
    );

    test(
      'Gauge Cluster integer range uses the same knobbed gauge treatment',
      () async {
        await testNocterm('ascii gauge cluster integer range', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.gaugeCluster,
              child: const IntegerField(
                label: 'tolerance',
                initialValue: 60,
                trackWidth: 10,
              ),
            ),
          );

          expect(tester.terminalState.containsText('[=====o-|--] 60'), isTrue);
        });
      },
    );

    test(
      'Gauge Cluster consumes the explicitly composed active skin',
      () async {
        await testNocterm('ascii gauge cluster composed skin', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemeProfile(
                skin: AsciiSkins.starConsole,
                componentTreatments: const [
                  AsciiComponentTreatment.gaugeCluster,
                ],
              ),
              child: const IntegerField(
                label: 'tolerance',
                initialValue: 60,
                trackWidth: 10,
              ),
            ),
          );

          expect(tester.terminalState.containsText('[*****o-|--] 60'), isTrue);
        });
      },
    );

    test(
      'range tracks render optional skin scale ticks at fixed scale positions',
      () async {
        await testNocterm('ascii range scale ticks', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.gaugeCluster,
              child: const IntegerField(
                label: 'volume',
                initialValue: 0,
                trackWidth: 18,
              ),
            ),
          );

          // Quarter-scale tick positions 4, 9, and 13 of the 18-cell track
          // carry the skin tick; the knob at position zero wins its cell.
          expect(
            tester.terminalState.containsText('[o---|----|---|----] 0'),
            isTrue,
          );
        });
      },
    );

    test(
      'the knob and fill win over scale ticks at shared positions',
      () async {
        await testNocterm('ascii range scale tick precedence', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.gaugeCluster,
              child: const IntegerField(
                label: 'volume',
                initialValue: 53,
                trackWidth: 18,
              ),
            ),
          );

          // The knob at value 53 lands on the middle tick position (9), so
          // that tick is hidden; fill covers the quarter tick at position 4
          // and only the three-quarter tick at position 13 remains visible.
          expect(
            tester.terminalState.containsText('[=========o---|----] 53'),
            isTrue,
          );
        });
      },
    );

    test(
      'Gauge Cluster unbounded stepper degrades without inventing a scale',
      () async {
        await testNocterm('ascii gauge cluster unbounded stepper', (
          tester,
        ) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.gaugeCluster,
              child: const IntegerField(label: 'count', initialValue: 5),
            ),
          );

          expect(tester.terminalState.containsText('[-] 5 [+]'), isTrue);
          expect(tester.terminalState.containsText('[=====-----]'), isFalse);
        });
      },
    );

    test('ASCII mode preserves stepper and range min/max clamping', () async {
      await testNocterm('ascii numeric bounds regression', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.gaugeCluster,
            child: SingleForm(
              onSuccess: (_) => null,
              children: const [
                IntegerField(
                  label: 'count',
                  initialValue: 2,
                  minimum: 0,
                  maximum: 2,
                ),
                DecimalField(
                  label: 'level',
                  minimum: 0,
                  maximum: 1,
                  step: 0.1,
                  initialValue: 1,
                ),
              ],
            ),
          ),
        );

        final stepper = tester.findState<IntegerFieldState>();
        await tester.sendArrowUp();
        expect(stepper.value, 2);
        await tester.sendKey(LogicalKey.home);
        expect(stepper.value, 0);
        await tester.sendArrowDown();
        expect(stepper.value, 0);

        await tester.sendTab();
        final range = tester.findState<DecimalFieldState>();
        await tester.sendArrowRight();
        expect(range.value, closeTo(1.0, 0.000001));
        await tester.sendKey(LogicalKey.home);
        expect(range.value, closeTo(0.0, 0.000001));
        await tester.sendArrowLeft();
        expect(range.value, closeTo(0.0, 0.000001));
      });
    });
  });
}
