import 'package:nocterm/nocterm.dart' hide isEmpty, isNotEmpty;
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

const _f1Key = KeyboardEvent(logicalKey: LogicalKey.f1);
const _escKey = KeyboardEvent(logicalKey: LogicalKey.escape);
const _ctrlN = KeyboardEvent(
  logicalKey: LogicalKey.keyN,
  modifiers: ModifierKeys(ctrl: true),
);

void main() {
  test('cluster provisioning form configures generated help and custom modal navigation', () async {
    await testNocterm('cluster provisioning generated help', (tester) async {
      await tester.pumpComponent(
        PaginatedForm(
          navigationChord: const FormKeyChord.ctrl(LogicalKey.keyN),
          vimNavigation: true,
          leadingHelpSections: const [
            FormHelpSection(
              title: 'Provisioning rules',
              lines: ['Cluster names must be unique per region.'],
            ),
          ],
          trailingHelpSections: const [
            FormHelpSection(
              title: 'Support',
              lines: ['Contact #platform-infra for quota increases.'],
            ),
          ],
          fieldHelpHints: const {
            'cluster name': ['Lowercase letters, digits, and hyphens only.'],
            'cidr block': ['Use a /16 RFC 1918 block such as 10.20.0.0/16.'],
          },
          onSuccess: (values) => 'Queued ${values['cluster name']}',
          fieldSets: const [
            FieldSet(
              name: 'Topology',
              children: [
                TextInput(label: 'cluster name'),
                IntegerField(
                  label: 'node count',
                  initialValue: 3,
                  minimum: 1,
                  maximum: 12,
                ),
              ],
            ),
            FieldSet(
              name: 'Networking',
              children: [
                TextInput(label: 'cidr block', initialValue: '10.0.0.0/16'),
                SwitchField(label: 'private endpoint'),
              ],
            ),
          ],
        ),
      );

      await tester.enterText('prod-eu-1');
      await tester.pump();

      // Open generated help with F1 and verify custom sections + chord label.
      await tester.sendKeyEvent(_f1Key);
      await tester.pump();

      expect(tester.terminalState.containsText('Form help'), isTrue);
      expect(tester.terminalState.containsText('Provisioning rules'), isTrue);
      expect(
        tester.terminalState.containsText(
          'Cluster names must be unique per region.',
        ),
        isTrue,
      );
      expect(tester.terminalState.containsText('Ctrl+N'), isTrue);
      expect(tester.terminalState.containsText('Support'), isTrue);
      expect(
        tester.terminalState.containsText(
          'Lowercase letters, digits, and hyphens only.',
        ),
        isTrue,
      );

      // Close help with Esc and verify the typed answer is intact.
      await tester.sendKeyEvent(_escKey);
      await tester.pump();
      expect(tester.terminalState.containsText('Form help'), isFalse);
      expect(tester.terminalState.containsText('prod-eu-1'), isTrue);

      // Enter navigation mode with Ctrl+N and press `l` (Vim alias) to move to Networking.
      await tester.sendKeyEvent(_ctrlN);
      await tester.pump();
      await tester.sendKeyEvent(
        const KeyboardEvent(logicalKey: LogicalKey.keyL, character: 'l'),
      );
      await tester.pump();

      expect(tester.terminalState.containsText('cidr block'), isTrue);
    }, size: const Size(90, 44));
  });
}
