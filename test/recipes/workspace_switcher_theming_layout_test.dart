import 'package:nocterm/nocterm.dart' hide isEmpty, isNotEmpty;
import 'package:noctua/noctua.dart';
import 'package:noctua/themes.dart';
import 'package:test/test.dart';

void main() {
  test('workspace switcher combines ambient color theme with per-field-set theme, structure, width, and layout overrides', () async {
    await testNocterm('workspace switcher theming layout', (tester) async {
      RotatingFormSubmission? submitted;

      await tester.pumpComponent(
        NoctermApp(
          title: 'Workspace switcher',
          theme: tokyoNight,
          child: RotatingForm(
            structureTheme: RotatingFormStructureTheme.cardShell,
            width: RotatingFormWidth.wide,
            layout: const FormLayout(
              padding: EdgeInsets.symmetric(horizontal: 2, vertical: 1),
              spacing: 1,
            ),
            onSuccess: (submission) {
              submitted = submission;
              return 'Applied ${submission.formName}';
            },
            fieldSets: [
              const FieldSet(
                name: 'Workspace',
                layout: FormLayout(
                  padding: EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                  spacing: 2,
                  actionAlignment: MainAxisAlignment.end,
                ),
                children: [
                  TextInput(label: 'workspace name', initialValue: 'core'),
                  SwitchField(label: 'auto sync', initialValue: true),
                ],
              ),
              FieldSet(
                name: 'Danger Zone',
                theme: rosePine,
                structureTheme: RotatingFormStructureTheme.modalFrame,
                width: RotatingFormWidth.compact,
                submitLabel: 'Reset workspace',
                children: [
                  const TextInput(label: 'confirm slug'),
                  ConfirmField(label: 'wipe cache', initialValue: 'yes'),
                ],
              ),
            ],
          ),
        ),
      );

      expect(tester.terminalState.containsText('workspace name'), isTrue);

      // Focus starts on `workspace name`; one Shift+Tab reaches Danger Zone.
      await tester.sendKeyEvent(
        const KeyboardEvent(
          logicalKey: LogicalKey.tab,
          modifiers: ModifierKeys(shift: true),
        ),
      );
      await tester.sendEnter();
      await tester.pump();
      await tester.pump();

      expect(tester.terminalState.containsText('Reset workspace'), isTrue);
      expect(tester.terminalState.containsText('confirm slug'), isTrue);

      // Focus starts on `confirm slug`; type "core", then tab past wipe cache to Reset workspace.
      await tester.enterText('core');
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendEnter();
      await tester.pump();

      expect(submitted, isNotNull);
      expect(submitted!.formName, 'Danger Zone');
      expect(submitted!.values['confirm slug'], 'core');
      expect(submitted!.values['wipe cache'], 'yes');
      expect(tester.terminalState.containsText('Applied Danger Zone'), isTrue);
    }, size: const Size(90, 26));
  });
}
