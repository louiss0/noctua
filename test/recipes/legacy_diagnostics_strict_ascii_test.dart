import 'package:nocterm/nocterm.dart' hide isEmpty, isNotEmpty;
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

bool _isStrictPrintableAscii(String text) {
  for (final rune in text.runes) {
    if (rune == 0x0A || rune == 0x0D) {
      continue;
    }
    if (rune < 0x20 || rune > 0x7E) {
      return false;
    }
  }
  return true;
}

void main() {
  test('legacy diagnostics form renders strict ASCII with selective treatments and nested scope override', () async {
    await testNocterm('legacy diagnostics strict ascii', (tester) async {
      Map<String, Object?>? saved;

      final profile = AsciiThemeProfile(
        skin: AsciiSkins.classicPlus,
        componentTreatments: const [
          AsciiComponentTreatment.gaugeCluster,
          AsciiComponentTreatment.cockpitChecklist,
        ],
        shellTreatment: AsciiShellTreatment.stepRail,
      );

      await tester.pumpComponent(
        AsciiThemeScope(
          profile: profile,
          child: PaginatedForm(
            structureTheme: PaginatedFormStructureTheme.cardShell,
            onSuccess: (values) {
              saved = values;
              return 'Captured diagnostics for ${values['host']}';
            },
            fieldSets: [
              FieldSet(
                name: 'Targets',
                children: [
                  const TextInput(label: 'host', initialValue: 'node-01'),
                  const IntegerField(
                    label: 'sample rate',
                    initialValue: 5,
                    minimum: 1,
                    maximum: 10,
                  ),
                  AsciiThemeScope(
                    profile: AsciiThemePresets.twinRail,
                    child: const CheckboxField(
                      label: 'include heap',
                      initialValue: true,
                    ),
                  ),
                ],
              ),
              FieldSet(
                name: 'Confirm',
                children: [
                  ConfirmField(label: 'collect dump', initialValue: 'yes'),
                ],
              ),
            ],
          ),
        ),
      );

      final firstScreen = tester.terminalState.getText();
      expect(_isStrictPrintableAscii(firstScreen), isTrue);
      expect(firstScreen, contains('Targets'));
      expect(firstScreen, contains('sample rate'));
      expect(firstScreen, contains('include heap'));

      // Advance to Confirm and submit.
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendEnter();
      await tester.pump();

      final secondScreen = tester.terminalState.getText();
      expect(_isStrictPrintableAscii(secondScreen), isTrue);

      await tester.sendTab();
      await tester.sendTab();
      await tester.sendEnter();
      await tester.pump();

      expect(saved, isNotNull);
      expect(saved!['host'], 'node-01');
      expect(saved!['sample rate'], 5);
      expect(saved!['include heap'], isTrue);
      expect(saved!['collect dump'], 'yes');
      expect(_isStrictPrintableAscii(tester.terminalState.getText()), isTrue);
    }, size: const Size(90, 26));
  });
}
