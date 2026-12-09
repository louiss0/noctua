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

        final frameCorner = tester.terminalState.getCellAt(0, 1)!;
        expect(frameCorner.char, '+');
        expect(frameCorner.style.color, accent);
      });
    });

    test('representative foundational skins route delimiters and control arrangements', () async {
      await testNocterm('ascii pipe ledger date', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.pipeLedger,
            child: DateField(
              label: 'pipe date',
              initialValue: Date(2026, 6, 1),
            ),
          ),
        );

        expect(terminalLine(tester, 1, 20), '| |2026|-|06|-|01| |');
      });

      await testNocterm('ascii caret gate time', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.caretGate,
            child: TimeField(label: 'gate time', initialValue: Time(9, 30)),
          ),
        );

        expect(terminalLine(tester, 1, 13), '<===========>');
        expect(terminalLine(tester, 2, 13), '| <09>:<30> |');
        expect(terminalLine(tester, 3, 13), '<===========>');
      });

      await testNocterm('ascii underscore month', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.underscoreTypeform,
            child: MonthField(
              label: 'quiet month',
              initialValue: Month(2026, 6),
            ),
          ),
        );

        expect(terminalLine(tester, 1, 13), ' [2026]-[06] ');
        expect(terminalLine(tester, 2, 13), '_____________');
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

    test('brackets all five segmented civil editor surfaces', () async {
      await testNocterm('ascii segment ledger all fields', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.segmentLedger,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DateField(
                  label: 'date',
                  standaloneFocused: false,
                  initialValue: Date(2026, 6, 1),
                ),
                MonthField(
                  label: 'month',
                  standaloneFocused: false,
                  initialValue: Month(2026, 12),
                ),
                WeekField(
                  label: 'week',
                  standaloneFocused: false,
                  initialValue: Week(2026, 48),
                ),
                TimeField(
                  label: 'time',
                  standaloneFocused: false,
                  initialValue: Time(9, 30),
                ),
                LocalDateTimeField(
                  label: 'local date time',
                  standaloneFocused: false,
                  initialValue: LocalDateTime(Date(2026, 6, 1), Time(9, 30)),
                ),
              ],
            ),
          ),
        );

        final output = tester.terminalState.getText();
        expect(output, contains('[2026]-[06]-[01]'));
        expect(output, contains('[2026]-[12]'));
        expect(output, contains('[2026]-[W48]'));
        expect(output, contains('[09]:[30]'));
        expect(output, contains('[2026]-[06]-[01]T[09]:[30]'));
      });
    });
  });

  group('Calendar Strip', () {
    test('renders the ISO week containing a valid week value', () async {
      await testNocterm('ascii calendar strip week', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.calendarStrip,
            child: WeekField(
              label: 'service week',
              initialValue: Week(2026, 23),
            ),
          ),
        );

        final output = tester.terminalState.getText();
        expect(output, contains('|M|T|W|T|F|S|S|'));
        expect(output, contains('|1|2|3|4|5|6|7|'));
        expect(output, contains('[2026]-[W23]'));
      });
    });

    test('widens cross-month ISO week cells without inventing dates', () async {
      await testNocterm('ascii calendar strip cross-month week', (
        tester,
      ) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.calendarStrip,
            child: WeekField(
              label: 'boundary week',
              initialValue: Week(2020, 53),
            ),
          ),
        );

        final output = tester.terminalState.getText();
        expect(output, contains('|M |T |W |T |F |S |S |'));
        expect(output, contains('|28|29|30|31| 1| 2| 3|'));
        expect(output, contains('[2020]-[W53]'));
      });
    });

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

    test('renders a valid month value as a compact month grid', () async {
      await testNocterm('ascii calendar strip month', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.calendarStrip,
            child: MonthField(
              label: 'service month',
              initialValue: Month(2026, 6),
            ),
          ),
        );

        final output = tester.terminalState.getText();
        expect(output, contains('|M |T |W |T |F |S |S |'));
        expect(output, contains('| 1| 2| 3| 4| 5| 6| 7|'));
        expect(output, contains('|29|30|  |  |  |  |  |'));
        expect(output, contains('[2026]-[06]'));
      });
    });

    test('keeps blank and impossible calendar input honestly blank', () async {
      await testNocterm('ascii calendar strip incomplete week', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.calendarStrip,
            child: const WeekField(label: 'service week'),
          ),
        );

        final blankOutput = tester.terminalState.getText();
        expect(blankOutput, contains('|M|T|W|T|F|S|S|'));
        expect(blankOutput, contains('| | | | | | | |'));
        expect(blankOutput, isNot(contains('|1|2|')));

        await tester.enterText('202153');
        final impossibleOutput = tester.terminalState.getText();
        expect(impossibleOutput, contains('[2021]-[W53]'));
        expect(impossibleOutput, contains('| | | | | | | |'));
        expect(impossibleOutput, isNot(contains('|1|2|')));
      });
    });

    test(
      'does not represent time or local date-time as calendar-only controls',
      () async {
        await testNocterm('ascii calendar strip time fallback', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.calendarStrip,
              child: TimeField(label: 'time', initialValue: Time(9, 30)),
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('[09]:[30]'));
          expect(output, isNot(contains('|M|T|W|T|F|S|S|')));
          expect(output, isNot(contains('|M |T |W |T |F |S |S |')));
        });

        await testNocterm('ascii calendar strip local date-time fallback', (
          tester,
        ) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.calendarStrip,
              child: LocalDateTimeField(
                label: 'starts',
                initialValue: LocalDateTime(Date(2026, 6, 1), Time(9, 30)),
              ),
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('[2026]-[06]-[01]T[09]:[30]'));
          expect(output, isNot(contains('|M|T|W|T|F|S|S|')));
          expect(output, isNot(contains('|M |T |W |T |F |S |S |')));
        });
      },
    );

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
    test('typing, stepping, incomplete drafts, keys, and submission survive Segment Ledger', () async {
      await testNocterm('ascii date interaction regression', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.segmentLedger,
            child: SingleForm(
              onSubmit: (values) => submitted = values,
              children: const [DateField(label: 'date')],
            ),
          ),
        );

        await tester.enterText('20260231');
        final state = tester.findState<DateFieldState>();
        expect(state.activeSegmentIndex, 2);
        expect(state.answer.isComplete, isTrue);
        expect(state.answer.hasValue, isFalse);

        await tester.sendArrowDown();
        expect(state.answer.segments[2], '30');
        await tester.sendArrowLeft();
        await tester.sendArrowUp();
        expect(state.answer.segments, ['2026', '03', '30']);
        await tester.sendBackspace();
        expect(state.answer.segments, ['2026', '0', '30']);
        expect(state.answer.isComplete, isFalse);
        expect(state.answer.value, isNull);
        expect(tester.terminalState.getText(), contains('[2026]-<0_>-[30]'));

        await tester.sendTab();
        await tester.sendEnter();

        final answer = submitted!['date']! as SegmentedCivilValue<Date>;
        expect(answer.segments, ['2026', '0', '30']);
        expect(answer.isComplete, isFalse);
        expect(answer.value, isNull);
      });
    });

    test('partial editing state survives paginated navigation under Calendar Strip', () async {
      await testNocterm('ascii date pagination retention', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.calendarStrip,
            child: PaginatedForm(
              onSubmit: (_) {},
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
        expect(terminalLine(tester, 1, 10), '2026-0_-__');
        expect(tester.terminalState.getText(), isNot(contains('[2026]')));
        expect(
          tester.terminalState.getText(),
          isNot(contains('+============')),
        );
      });
    });
  });
}
