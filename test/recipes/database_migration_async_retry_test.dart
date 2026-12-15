import 'dart:async';

import 'package:nocterm/nocterm.dart' hide isEmpty, isNotEmpty;
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

Future<void> _settle(NoctermTester tester) async {
  await Future<void>.delayed(Duration.zero);
  await tester.pump();
  await Future<void>.delayed(Duration.zero);
  await tester.pump();
}

void main() {
  test('database migration runner supports cancellation and operational error retry', () async {
    await testNocterm('database migration async retry', (tester) async {
      var cancelCalls = 0;
      var runAttempts = 0;
      final firstValidation = Completer<ValidationResult>();
      final secondSuccess = Completer<String?>();
      final receivedRevisions = <Object?>[];

      await tester.pumpComponent(
        SingleForm(
          title: 'Database migration',
          submitLabel: 'Run migration',
          validatingMessage: 'Checking migration plan...',
          processingMessage: 'Applying migration...',
          onCancel: () {
            cancelCalls++;
          },
          validate: (values) {
            if (!firstValidation.isCompleted) {
              return firstValidation.future;
            }
            return const ValidationSuccess();
          },
          onSuccess: (values) async {
            runAttempts++;
            receivedRevisions.add(values['target revision']);
            if (runAttempts == 1) {
              throw StateError('Lock timeout on migrations table');
            }
            return secondSuccess.future;
          },
          children: [
            const TextInput(label: 'environment', initialValue: 'staging'),
            const TextInput(label: 'target revision', initialValue: '2026_004'),
            ConfirmField(label: 'apply migration', initialValue: 'yes'),
          ],
        ),
      );

      // Move past the 3 fields to Run migration and trigger async validation.
      for (var i = 0; i < 3; i++) {
        await tester.sendTab();
      }
      await tester.sendEnter();
      await tester.pump();

      expect(
        tester.terminalState.containsText('Checking migration plan...'),
        isTrue,
      );

      // Cancel the in-flight validation.
      await tester.sendTab();
      await tester.sendEnter();
      await _settle(tester);

      expect(cancelCalls, 1);
      expect(
        tester.terminalState.containsText('Checking migration plan...'),
        isFalse,
      );

      // Late completion from the cancelled validation is ignored.
      firstValidation.complete(const ValidationSuccess());
      await _settle(tester);
      expect(runAttempts, 0);

      // Submit again: validation passes, first onSuccess throws an operational error.
      await tester.sendEnter();
      await _settle(tester);

      expect(runAttempts, 1);
      expect(
        tester.terminalState.containsText('Lock timeout on migrations table'),
        isTrue,
      );
      expect(tester.terminalState.containsText('Retry'), isTrue);

      // Activate Retry to re-run onSuccess with the same fixed submission.
      await tester.sendTab();
      await tester.sendEnter();
      await tester.pump();

      expect(
        tester.terminalState.containsText('Applying migration...'),
        isTrue,
      );

      secondSuccess.complete('Applied 2026_004 to staging');
      await _settle(tester);

      expect(runAttempts, 2);
      expect(receivedRevisions, ['2026_004', '2026_004']);
      expect(
        tester.terminalState.containsText('Applied 2026_004 to staging'),
        isTrue,
      );
    }, size: const Size(90, 30));
  });
}
