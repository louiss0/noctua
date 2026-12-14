import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

void main() {
  group('steppers', () {
    test('integer stepper emits int and clamps arrow adjustment', () async {
      await testNocterm('integer stepper', (tester) async {
        await tester.pumpComponent(
          const IntegerField(
            label: 'age',
            initialValue: 18,
            minimum: 0,
            maximum: 20,
          ),
        );

        final state = tester.findState<IntegerFieldState>();
        expect(state.value, 18);
        expect(state.readValue(), isA<int>());

        await tester.sendArrowUp();
        expect(state.value, 19);
        await tester.sendArrowDown();
        await tester.sendArrowDown();
        expect(state.value, 17);
        await tester.sendKey(LogicalKey.end);
        expect(state.value, 20);
        await tester.sendArrowUp();
        expect(state.value, 20);
        await tester.sendKey(LogicalKey.home);
        expect(state.value, 0);
        expect(tester.terminalState.containsText('age'), isTrue);
      });
    });

    test(
      'decimal stepper emits double, snaps steps, and uses large increments',
      () async {
        await testNocterm('decimal stepper', (tester) async {
          await tester.pumpComponent(
            const DecimalField(
              label: 'ratio',
              initialValue: 0.2,
              minimum: 0,
              maximum: 1,
              step: 0.2,
              pageStep: 0.4,
            ),
          );

          final state = tester.findState<DecimalFieldState>();
          expect(state.value, isA<double>());
          await tester.sendArrowUp();
          expect(state.value, closeTo(0.4, 0.000001));
          await tester.sendKey(LogicalKey.pageUp);
          expect(state.value, closeTo(0.8, 0.000001));
          await tester.sendKey(LogicalKey.pageUp);
          expect(state.value, closeTo(1.0, 0.000001));
        });
      },
    );
  });

  group('ranges', () {
    test(
      'integer range uses typed values, step/large adjustment, and bounds',
      () async {
        await testNocterm('integer range', (tester) async {
          await tester.pumpComponent(
            const IntegerField(
              label: 'completion',
              initialValue: 30,
              minimum: 0,
              maximum: 100,
            ),
          );

          final state = tester.findState<IntegerFieldState>();
          expect(state.value, 30);
          expect(state.readValue(), isA<int>());

          await tester.sendArrowRight();
          expect(state.value, 31);
          await tester.sendKey(LogicalKey.pageUp);
          expect(state.value, 41);
          await tester.sendKey(LogicalKey.end);
          expect(state.value, 100);
          await tester.sendArrowRight();
          expect(state.value, 100);
          await tester.sendKey(LogicalKey.home);
          expect(state.value, 0);
          expect(tester.terminalState.containsText('completion'), isTrue);
        });
      },
    );

    test(
      'decimal range snaps decimal steps without binary artifacts',
      () async {
        await testNocterm('decimal range', (tester) async {
          await tester.pumpComponent(
            const DecimalField(
              label: 'opacity',
              minimum: 0,
              maximum: 1,
              step: 0.1,
              initialValue: 0.3,
            ),
          );

          final state = tester.findState<DecimalFieldState>();
          await tester.sendArrowRight();
          expect(state.value, closeTo(0.4, 0.000001));
          expect(state.displayText, contains('0.4'));
          await tester.sendKey(LogicalKey.end);
          expect(state.value, closeTo(1.0, 0.000001));
        });
      },
    );

    test(
      'form emission contains natural typed stepper and range values',
      () async {
        await testNocterm('typed numeric form emission', (tester) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            SingleForm(
              onSuccess: (values) {
                submitted = values;
                return null;
              },
              children: const [
                IntegerField(label: 'count', initialValue: 2),
                DecimalField(
                  label: 'level',
                  minimum: 0,
                  maximum: 5,
                  step: 0.5,
                  initialValue: 2.5,
                ),
              ],
            ),
          );

          await tester.sendArrowUp();
          await tester.sendTab();
          await tester.sendArrowRight();
          await tester.sendTab();
          await tester.sendEnter();

          expect(submitted, {'count': 3, 'level': 3.0});
        });
      },
    );
  });
}
