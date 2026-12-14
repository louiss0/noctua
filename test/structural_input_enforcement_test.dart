import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

void main() {
  group('structural input enforcement', () {
    test('integer input rejects letters, submits int, and submits partial input as null', () async {
      await testNocterm('structural integer input', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (values) {
              submitted = values;
              return null;
            },
            children: const [IntegerInput(label: 'count')],
          ),
        );

        await tester.enterText('12a34');
        expect(tester.findState<IntegerInputState>().text, '1234');
        expect(tester.terminalState.containsText('rejected'), isTrue);

        await tester.sendTab();
        await tester.sendEnter();
        expect(submitted, {'count': 1234});
        expect(submitted!['count'], isA<int>());
      });
    });

    test(
      'decimal input allows transient text but emits only complete doubles',
      () async {
        await testNocterm('structural decimal input', (tester) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            SingleForm(
              onSuccess: (values) {
                submitted = values;
                return null;
              },
              children: const [DecimalInput(label: 'amount')],
            ),
          );

          await tester.enterText('5.');
          expect(tester.findState<DecimalInputState>().text, '5.');
          await tester.sendTab();
          await tester.sendEnter();
          expect(submitted, {'amount': null});

          await tester.sendKeyEvent(
            const KeyboardEvent(
              logicalKey: LogicalKey.tab,
              modifiers: ModifierKeys(shift: true),
            ),
          );
          await tester.enterText('25x');
          expect(tester.findState<DecimalInputState>().text, '5.25');
          await tester.sendTab();
          await tester.sendEnter();
          expect(submitted, {'amount': 5.25});
          expect(submitted!['amount'], isA<double>());
        });
      },
    );

    test('numeric paste-like insertion is rejected atomically', () async {
      await testNocterm('structural numeric paste atomicity', (tester) async {
        await tester.pumpComponent(
          const IntegerInput(label: 'count', initialValue: '12'),
        );

        ClipboardManager.copy('x34');
        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.keyV,
            modifiers: ModifierKeys(ctrl: true),
          ),
        );
        expect(tester.findState<IntegerInputState>().text, '12');
        expect(tester.terminalState.containsText('rejected'), isTrue);

        ClipboardManager.copy('34');
        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.keyV,
            modifiers: ModifierKeys(ctrl: true),
          ),
        );
        expect(tester.findState<IntegerInputState>().text, '1234');
      });
    });

    test('integer and decimal controls emit typed bounded values', () async {
      await testNocterm('structural numeric controls', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (values) {
              submitted = values;
              return null;
            },
            children: const [
              IntegerField(
                label: 'count',
                minimum: 0,
                maximum: 2,
                initialValue: 2,
              ),
              DecimalField(
                label: 'level',
                minimum: 0,
                maximum: 1,
                step: 0.25,
                initialValue: 0.75,
              ),
            ],
          ),
        );

        await tester.sendArrowUp();
        await tester.sendTab();
        await tester.sendArrowUp();
        await tester.sendTab();
        await tester.sendEnter();

        expect(submitted, {'count': 2, 'level': 1.0});
        expect(submitted!['count'], isA<int>());
        expect(submitted!['level'], isA<double>());
      });
    });

    test('date input is calendar-aware and emits Date or null', () async {
      await testNocterm('structural date input', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (values) {
              submitted = values;
              return null;
            },
            children: const [DateField(label: 'date')],
          ),
        );

        expect(tester.terminalState.containsText('____-__-__'), isTrue);
        await tester.enterText('20230231');
        final state = tester.findState<DateFieldState>();
        expect(state.readValue(), isNull);
        expect(tester.terminalState.containsText('rejected'), isTrue);

        await tester.sendTab();
        await tester.sendEnter();
        expect(submitted, {'date': null});
      });
    });

    test('date input accepts leap-day and emits a typed Date', () async {
      await testNocterm('structural leap date input', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (values) {
              submitted = values;
              return null;
            },
            children: const [DateField(label: 'date')],
          ),
        );

        await tester.enterText('20240229');
        await tester.sendTab();
        await tester.sendEnter();
        expect(submitted, {'date': Date(2024, 2, 29)});
        expect(submitted!['date'], isA<Date>());
      });
    });

    test(
      'time input constrains hour and minute ranges and emits Time',
      () async {
        await testNocterm('structural time input', (tester) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            SingleForm(
              onSuccess: (values) {
                submitted = values;
                return null;
              },
              children: const [TimeField(label: 'time')],
            ),
          );

          await tester.enterText('2369');
          expect(tester.findState<TimeFieldState>().readValue(), isNull);
          expect(tester.terminalState.containsText('rejected'), isTrue);

          await tester.enterText('05');
          expect(tester.findState<TimeFieldState>().segments, ['23', '05']);
          await tester.sendTab();
          await tester.sendEnter();
          expect(submitted, {'time': Time(23, 5)});
        });
      },
    );

    test('file pickers emit structured selected path values', () async {
      await testNocterm('structural file pickers', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (values) {
              submitted = values;
              return null;
            },
            children: const [
              SingleFilePickerField(
                label: 'config',
                initialValue: 'pubspec.yaml',
              ),
              MultiFilePickerField(
                label: 'inputs',
                initialValues: ['README.md'],
              ),
            ],
          ),
        );

        await tester.sendTab();
        await tester.sendTab();
        await tester.sendEnter();

        expect(submitted!['config'], isA<FilePathValue>());
        expect((submitted!['config']! as FilePathValue).path, 'pubspec.yaml');
        expect(submitted!['inputs'], isA<List>());
        expect((submitted!['inputs']! as List).single, isA<FilePathValue>());
        expect(
          ((submitted!['inputs']! as List).single as FilePathValue).path,
          'README.md',
        );
      });
    });

    test(
      'hex color input enforces fixed hexadecimal grammar and emits RgbColor',
      () async {
        await testNocterm('structural hex color input', (tester) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            SingleForm(
              onSuccess: (values) {
                submitted = values;
                return null;
              },
              children: const [ColorInput(label: 'accent')],
            ),
          );

          expect(tester.terminalState.containsText('#______'), isTrue);
          await tester.enterText('#ff00aaxz');
          expect(
            tester.findState<ColorInputState>().value,
            const RgbColor(255, 0, 170),
          );
          expect(tester.terminalState.containsText('rejected'), isTrue);

          await tester.sendTab();
          await tester.sendEnter();
          expect(submitted, {'accent': const RgbColor(255, 0, 170)});
        });
      },
    );

    test('palette field emits RgbColor without typed syntax', () async {
      await testNocterm('structural palette field', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (values) {
              submitted = values;
              return null;
            },
            children: const [
              ColorPaletteField(
                label: 'accent',
                initialValue: RgbColor(255, 0, 0),
              ),
            ],
          ),
        );

        await tester.sendTab();
        await tester.sendEnter();
        expect(submitted, {'accent': const RgbColor(255, 0, 0)});
      });
    });
  });
}
