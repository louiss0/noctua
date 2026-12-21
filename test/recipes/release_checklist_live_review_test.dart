import 'package:nocterm/nocterm.dart' hide isEmpty, isNotEmpty;
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

void main() {
  test('release checklist reviews all field sets, masks secrets, jumps back to edit, and submits from review', () async {
    await testNocterm('release checklist live review', (tester) async {
      Map<String, Object?>? published;

      await tester.pumpComponent(
        PaginatedForm(
          review: PaginatedFormReview(
            heading: 'Release summary',
            presentation: PaginatedFormReviewPresentation.editable,
            showsSubmissionStatus: true,
            submitLabel: 'Publish release',
            sensitiveLabels: {'signing key'},
          ),
          structureTheme: PaginatedFormStructureTheme.cardShell,
          onSuccess: (values) {
            published = values;
            return 'Published ${values['version']} (${values['channel']})';
          },
          fieldSets: [
            FieldSet(
              name: 'Release',
              children: [
                const TextInput(label: 'version', initialValue: '1.4.0'),
                Select<String>(
                  label: 'channel',
                  options: const [
                    ChoiceOption(
                      value: 'stable',
                      label: 'Stable',
                      initiallySelected: true,
                    ),
                    ChoiceOption(value: 'beta', label: 'Beta'),
                  ],
                ),
              ],
            ),
            const FieldSet(
              name: 'Credentials',
              children: [
                PasswordInput(label: 'signing key', initialValue: 'topsecret'),
                TextInput(label: 'deployer', initialValue: 'ci-bot'),
              ],
            ),
          ],
        ),
      );

      // Step 1 -> Step 2 (Tab past version, channel -> Next >)
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendEnter();
      await tester.pump();

      // Step 2 -> Step 3 (Tab past signing key, deployer, < Back -> Next >)
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendEnter();
      await tester.pump();

      // Review displays answers, masks signing key, and hosts Publish release.
      expect(tester.terminalState.containsText('Release summary'), isTrue);
      expect(tester.terminalState.containsText('1.4.0'), isTrue);
      expect(tester.terminalState.containsText('ci-bot'), isTrue);
      expect(tester.terminalState.containsText('topsecret'), isFalse);
      expect(tester.terminalState.containsText('Publish release'), isTrue);

      // Activate the first row to jump back to its source field on Release.
      await tester.sendEnter();
      await tester.pump();

      // Append "-rc1" to version.
      await tester.enterText('-rc1');
      await tester.pump();

      // Advance back to Review (Step 1 -> Step 2 -> Step 3).
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendEnter();
      await tester.pump();

      await tester.sendTab();
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendEnter();
      await tester.pump();

      expect(tester.terminalState.containsText('1.4.0-rc1'), isTrue);

      // Tab past the four rows and two Edit actions to Publish release.
      for (var i = 0; i < 6; i++) {
        await tester.sendTab();
      }
      await tester.sendEnter();
      await tester.pump();

      expect(published, isNotNull);
      expect(published!['version'], '1.4.0-rc1');
      expect(published!['channel'], 'stable');
      expect(published!['signing key'], 'topsecret');
      expect(published!['deployer'], 'ci-bot');
      expect(
        tester.terminalState.containsText('Published 1.4.0-rc1 (stable)'),
        isTrue,
      );
    }, size: const Size(90, 30));
  });
}
