import 'package:nocterm/nocterm.dart' hide isEmpty, isNotEmpty;
import 'package:noctua/noctua.dart';
import 'package:noctua/themes.dart';
import 'package:test/test.dart';

void main() {
  test('incident command console rotates independent workflows with per-set overrides and resets state on switch', () async {
    await testNocterm('incident command rotating form', (tester) async {
      final changes = <RotatingFormChange>[];
      RotatingFormSubmission? submitted;

      await tester.pumpComponent(
        NoctermApp(
          title: 'Incident command',
          theme: tokyoNight,
          child: RotatingForm(
            structureTheme: RotatingFormStructureTheme.cardShell,
            width: RotatingFormWidth.full,
            submitLabel: 'Record incident',
            onFormChanged: changes.add,
            onSuccess: (submission) {
              submitted = submission;
              return '${submission.formName}: ${submission.values.values.first}';
            },
            fieldSets: [
              FieldSet(
                name: 'Declare',
                children: [
                  const TextInput(label: 'incident title'),
                  Select<String>(
                    label: 'severity',
                    options: const [
                      ChoiceOption(
                        value: 'sev2',
                        label: 'SEV-2',
                        initiallySelected: true,
                      ),
                      ChoiceOption(value: 'sev1', label: 'SEV-1'),
                    ],
                  ),
                ],
              ),
              const FieldSet(
                name: 'Escalate',
                structureTheme: RotatingFormStructureTheme.inverseBands,
                width: RotatingFormWidth.wide,
                submitLabel: 'Notify on-call',
                theme: rosePine,
                children: [
                  TextInput(label: 'service'),
                  TextInput(label: 'reason'),
                ],
              ),
              const FieldSet(
                name: 'Resolve',
                submitLabel: 'Close incident',
                children: [TextInput(label: 'summary')],
              ),
            ],
          ),
        ),
      );

      const shiftTab = KeyboardEvent(
        logicalKey: LogicalKey.tab,
        modifiers: ModifierKeys(shift: true),
      );

      // Focus starts on the active field set's first field (`incident title`).
      await tester.enterText('API elevated 5xx');
      await tester.pump();
      expect(tester.terminalState.containsText('API elevated 5xx'), isTrue);

      // Shift+Tab twice reaches Escalate (Resolve is 1 step back, Escalate is 2).
      await tester.sendKeyEvent(shiftTab);
      await tester.sendKeyEvent(shiftTab);
      await tester.sendEnter();
      await tester.pump();
      await tester.pump();

      expect(changes, hasLength(1));
      expect(changes.single.previousIndex, 0);
      expect(changes.single.activeIndex, 1);
      expect(changes.single.activeName, 'Escalate');
      expect(tester.terminalState.containsText('Notify on-call'), isTrue);

      // Switch back to Declare (Shift+Tab 3 times: Resolve -> Escalate -> Declare).
      await tester.sendKeyEvent(shiftTab);
      await tester.sendKeyEvent(shiftTab);
      await tester.sendKeyEvent(shiftTab);
      await tester.sendEnter();
      await tester.pump();
      await tester.pump();

      expect(changes, hasLength(2));
      expect(changes.last.activeName, 'Declare');
      expect(tester.terminalState.containsText('API elevated 5xx'), isFalse);

      // Switch to Escalate, fill fields, and submit.
      await tester.sendKeyEvent(shiftTab);
      await tester.sendKeyEvent(shiftTab);
      await tester.sendEnter();
      await tester.pump();
      await tester.pump();

      // Focus is now on `service`.
      await tester.enterText('checkout-api');
      await tester.sendTab();
      await tester.enterText('latency > 2s');
      await tester.sendTab();
      await tester.sendEnter();
      await tester.pump();

      expect(submitted, isNotNull);
      expect(submitted!.formName, 'Escalate');
      expect(submitted!.formIndex, 1);
      expect(submitted!.values, {
        'service': 'checkout-api',
        'reason': 'latency > 2s',
      });
      expect(
        tester.terminalState.containsText('Escalate: checkout-api'),
        isTrue,
      );
    }, size: const Size(90, 26));
  });
}
