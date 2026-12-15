import 'package:nocterm/nocterm.dart' hide isEmpty, isNotEmpty;
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

void main() {
  test('audit intake keeps submit pinned while overflowing body follows focus on Tab', () async {
    await testNocterm('audit intake overflow scrolling', (tester) async {
      Map<String, Object?>? saved;

      await tester.pumpComponent(
        SingleForm(
          title: 'Audit intake',
          submitLabel: 'File audit',
          structureTheme: SingleFormStructureTheme.cardShell,
          layout: const FormLayout(
            padding: EdgeInsets.symmetric(horizontal: 2, vertical: 1),
            spacing: 1,
            actionAlignment: MainAxisAlignment.end,
          ),
          onSuccess: (values) {
            saved = values;
            return 'Filed audit for ${values['system']}';
          },
          children: const [
            FormNote('Complete every section before filing.', label: 'Scope'),
            TextInput(label: 'system', initialValue: 'billing-api'),
            TextInput(label: 'owner', initialValue: 'payments-team'),
            TextInput(label: 'environment', initialValue: 'production'),
            TextInput(label: 'ticket', initialValue: 'SEC-402'),
            FormNote(
              'Provide evidence links and sign-off details.',
              label: 'Evidence',
            ),
            TextInput(label: 'log archive', initialValue: 's3://audit/402'),
            TextInput(label: 'reviewer', initialValue: 'auditor-1'),
            CheckboxField(label: 'controls verified', initialValue: true),
          ],
        ),
      );

      // Even in an 18-row viewport, the pinned submit region and scrollbar stay visible.
      expect(tester.terminalState.containsText('File audit'), isTrue);
      expect(tester.terminalState.containsText('system'), isTrue);
      expect(tester.terminalState.containsText('controls verified'), isFalse);

      // Tab down through all 7 fields so focus-following scroll reveals `controls verified`.
      for (var i = 0; i < 6; i++) {
        await tester.sendTab();
      }
      await tester.pump();

      expect(tester.terminalState.containsText('controls verified'), isTrue);
      expect(tester.terminalState.containsText('File audit'), isTrue);

      // Tab once more to File audit and submit.
      await tester.sendTab();
      await tester.sendEnter();
      await tester.pump();

      expect(saved, isNotNull);
      expect(saved!['system'], 'billing-api');
      expect(saved!['owner'], 'payments-team');
      expect(saved!['reviewer'], 'auditor-1');
      expect(saved!['controls verified'], isTrue);
    }, size: const Size(80, 18));
  });
}
