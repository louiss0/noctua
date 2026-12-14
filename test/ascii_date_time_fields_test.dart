import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

String terminalLine(NoctermTester tester, int y, int width) {
  return tester.terminalState.getTextAt(0, y, length: width)!;
}

void main() {
  group('universal ASCII skins', () {
    test('Classic Plus frames and delimits segmented date input', () async {
      await testNocterm('ascii classic date field', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.classicPlus,
            child: DateField(
              label: 'service date',
              initialValue: Date(2026, 6, 1),
            ),
          ),
        );

        final output = tester.terminalState.getText();
        expect(output, contains('[2026]-[06]-[01]'));
        expect(output, contains('+'));
        expect(output, isNot(contains('┏')));
        expect(output, isNot(contains('┓')));
        expect(output, isNot(contains('┗')));
        expect(output, isNot(contains('┛')));

        final activeYear = tester.terminalState.findText('[2026]').first;
        expect(
          tester.terminalState
              .getCellAt(activeYear.x, activeYear.y)!
              .style
              .fontWeight,
          FontWeight.bold,
        );
        await tester.sendArrowRight();
        final activeMonth = tester.terminalState.findText('[06]').first;
        expect(
          tester.terminalState
              .getCellAt(activeMonth.x, activeMonth.y)!
              .style
              .fontWeight,
          FontWeight.bold,
        );
      });
    });

    test('control frame colors come from the ambient color theme', () async {
      await testNocterm('ascii date ambient frame color', (tester) async {
        const accent = Color(0xabcdef);
        await tester.pumpComponent(
          TuiTheme(
            data: TuiThemeData.dark.copyWith(primary: accent),
            child: AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: DateField(
                label: 'service date',
                initialValue: Date(2026, 6, 1),
              ),
            ),
          ),
        );

        final frameCorner = tester.terminalState.getCellAt(0, 2)!;
        expect(frameCorner.char, '+');
        expect(frameCorner.style.color, accent);
      });
    });
  });

  group('Segment Ledger', () {
    test('marks the active date segment with angle brackets', () async {
      await testNocterm('ascii segment ledger active segment', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.segmentLedger,
            child: DateField(
              label: 'launch date',
              initialValue: Date(2026, 6, 1),
            ),
          ),
        );

        await tester.sendArrowRight();

        expect(tester.terminalState.getText(), contains('[2026]-<06>-[01]'));
      });
    });

    test('marks active time segments without relying on color alone', () async {
      await testNocterm('ascii segment ledger active time segment', (
        tester,
      ) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.segmentLedger,
            child: TimeField(label: 'launch time', initialValue: Time(9, 30)),
          ),
        );

        await tester.sendArrowRight();

        expect(tester.terminalState.getText(), contains('[09]:<30>'));
      });
    });
  });

  group('Calendar Strip', () {
    test('renders the week containing a valid date value', () async {
      await testNocterm('ascii calendar strip date', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.calendarStrip,
            child: DateField(
              label: 'service date',
              initialValue: Date(2026, 6, 3),
            ),
          ),
        );

        final output = tester.terminalState.getText();
        expect(output, contains('|M|T|W|T|F|S|S|'));
        expect(output, contains('|1|2|3|4|5|6|7|'));
        expect(output, contains('[2026]-[06]-[03]'));
      });
    });

    test(
      'composes with Segment Ledger and the ordinary skin control frame',
      () async {
        await testNocterm('ascii calendar strip segment ledger composition', (
          tester,
        ) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemeProfile(
                skin: AsciiSkins.softSlash,
                componentTreatments: const [
                  AsciiComponentTreatment.segmentLedger,
                  AsciiComponentTreatment.calendarStrip,
                ],
              ),
              child: DateField(
                label: 'service date',
                initialValue: Date(2026, 6, 3),
              ),
            ),
          );

          await tester.sendArrowRight();

          final output = tester.terminalState.getText();
          expect(output, contains('|M|T|W|T|F|S|S|'));
          expect(output, contains('|1|2|3|4|5|6|7|'));
          expect(output, contains('[2026]-<06>-[03]'));
          expect(output, contains('/==================\\'));
        });
      },
    );
  });

  group('interaction regression', () {
    test('partial editing state survives paginated navigation under Calendar Strip', () async {
      await testNocterm('ascii date pagination retention', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.calendarStrip,
            child: PaginatedForm(
              onSuccess: (_) => null,
              fieldSets: const [
                FieldSet(
                  name: 'When',
                  children: [DateField(label: 'date')],
                ),
                FieldSet(
                  name: 'Other',
                  children: [TimeField(label: 'time')],
                ),
              ],
            ),
          ),
        );

        await tester.enterText('20260');
        final state = tester.findState<DateFieldState>();
        expect(state.answer.segments, ['2026', '0', '']);

        await tester.sendTab();
        await tester.sendEnter();
        expect(tester.terminalState.containsText('Step 2/2: Other'), isTrue);

        await tester.sendTab();
        await tester.sendEnter();
        expect(tester.terminalState.containsText('Step 1/2: When'), isTrue);
        expect(state.answer.segments, ['2026', '0', '']);
        expect(tester.terminalState.getText(), contains('[2026]-[0_]-[__]'));
      });
    });
  });

  group('strict ASCII and compatibility', () {
    test(
      'controlled chrome is strict ASCII while a Unicode label survives',
      () async {
        await testNocterm('ascii date strict chrome user label', (
          tester,
        ) async {
          const label = 'café 雪 date';
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: DateField(label: label, initialValue: Date(2026, 6, 1)),
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains(label));
          final chromeOnly = output.replaceAll(label, '');
          for (final rune in chromeOnly.runes) {
            expect(
              rune,
              lessThanOrEqualTo(0x7f),
              reason: 'Noctua-owned date/time chrome emitted non-ASCII',
            );
          }
        });
      },
    );

    test('no ASCII scope preserves compatibility rendering exactly', () async {
      await testNocterm('compatibility date rendering', (tester) async {
        await tester.pumpComponent(const DateField(label: 'date'));

        await tester.enterText('20260');

        expect(terminalLine(tester, 0, 6), '> date');
        expect(terminalLine(tester, 2, 10), '2026-0_-__');
        expect(tester.terminalState.getText(), isNot(contains('[2026]')));
        expect(
          tester.terminalState.getText(),
          isNot(contains('+============')),
        );
      });
    });
  });
}
