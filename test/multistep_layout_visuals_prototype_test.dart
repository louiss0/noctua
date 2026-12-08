import 'package:nocterm/nocterm.dart';
import 'package:test/test.dart';

import '../example/multistep_layout_visuals_prototype.dart';

void main() {
  test('all ten layout visuals render with bottom pagination', () async {
    await testNocterm('multistep layout visuals', size: const Size(100, 30), (
      tester,
    ) async {
      await tester.pumpComponent(const MultistepLayoutVisualsPrototype());

      const names = [
        'Card shell',
        'Rules minimal',
        'Step rail',
        'Summary aside',
        'Stepper header',
        'Sectioned ledger',
        'Modal frame',
        'Inverse bands',
        'Adaptive grid',
        'Progress edge',
      ];

      for (final name in names) {
        expect(tester.terminalState.containsText(name), isTrue, reason: name);
        expect(tester.terminalState.containsText('wide 80%'), isTrue);
        expect(tester.terminalState.containsText('Next >'), isTrue);
        final next = tester.terminalState.findText('Next >').first;
        expect(next.y, greaterThanOrEqualTo(25), reason: name);
        await tester.sendKeyEvent(
          const KeyboardEvent(logicalKey: LogicalKey.arrowRight),
        );
        await tester.pump();
      }

      expect(tester.terminalState.containsText('Card shell'), isTrue);
    });
  });

  test('width and step-position state cycle explicitly', () async {
    await testNocterm('multistep layout state', size: const Size(100, 30), (
      tester,
    ) async {
      await tester.pumpComponent(const MultistepLayoutVisualsPrototype());

      expect(tester.terminalState.containsText('wide 80%'), isTrue);
      expect(tester.terminalState.containsText('step middle'), isTrue);

      await tester.sendKeyEvent(
        const KeyboardEvent(logicalKey: LogicalKey.keyW),
      );
      await tester.pump();
      expect(tester.terminalState.containsText('full 100%'), isTrue);

      await tester.sendKeyEvent(
        const KeyboardEvent(logicalKey: LogicalKey.keyW),
      );
      await tester.pump();
      expect(tester.terminalState.containsText('compact 60%'), isTrue);

      await tester.sendKeyEvent(
        const KeyboardEvent(logicalKey: LogicalKey.keyP),
      );
      await tester.pump();
      expect(tester.terminalState.containsText('step last'), isTrue);
      expect(tester.terminalState.containsText('Submit'), isTrue);
    });
  });
}
