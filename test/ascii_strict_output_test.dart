import 'package:nocterm/nocterm.dart' hide isEmpty;
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

const _strictContactOptions = [
  ChoiceOption<String>(value: 'email', label: 'Email'),
  ChoiceOption<String>(value: 'phone', label: 'Phone'),
];

Future<void> _settleAsync(NoctermTester tester) async {
  await Future<void>.delayed(Duration.zero);
  await tester.pump();
}

Future<void> _advanceOnePage(NoctermTester tester) async {
  await tester.sendKeyEvent(
    const KeyboardEvent(
      logicalKey: LogicalKey.keyX,
      modifiers: ModifierKeys(ctrl: true),
    ),
  );
  await tester.sendKeyEvent(
    const KeyboardEvent(logicalKey: LogicalKey.arrowRight),
  );
  await tester.sendKeyEvent(const KeyboardEvent(logicalKey: LogicalKey.escape));
}

void _expectStrictAsciiTerminal(
  NoctermTester tester, {
  List<String> preservedUserText = const [],
}) {
  var output = tester.terminalState.getText();
  for (final userText in preservedUserText) {
    output = output.replaceAll(userText, '');
  }
  for (final rune in output.runes) {
    expect(
      rune == 0x0a || (rune >= 0x20 && rune <= 0x7e),
      isTrue,
      reason:
          'Noctua-owned chrome emitted non-printable-ASCII rune '
          'U+${rune.toRadixString(16).padLeft(4, '0')}',
    );
  }
}

void main() {
  group('ASCII strict-output acceptance', () {
    test('controlled composite field and shell output is printable ASCII across navigation', () async {
      await testNocterm(
        'integration strict composite output',
        size: const Size(110, 42),
        (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemeProfile(
                skin: AsciiSkins.classicPlus,
                componentTreatments: const [
                  AsciiComponentTreatment.gaugeCluster,
                  AsciiComponentTreatment.segmentLedger,
                  AsciiComponentTreatment.vaultDoor,
                  AsciiComponentTreatment.cockpitChecklist,
                ],
                shellTreatment: AsciiShellTreatment.stepRail,
              ),
              child: PaginatedForm(
                onSuccess: (_) => null,
                fieldSets: [
                  FieldSet(
                    name: 'Profile',
                    children: [
                      const TextInput(
                        label: 'name',
                        initialValue: 'Ada',
                        width: 18,
                      ),
                      const PasswordInput(
                        label: 'password',
                        initialValue: 'secret',
                        width: 18,
                      ),
                      const CheckboxField(label: 'enabled', initialValue: true),
                      ConfirmField(label: 'confirm', initialValue: 'yes'),
                      Select<String>(
                        label: 'contact',
                        horizontal: true,
                        options: _strictContactOptions,
                        initialValue: 'email',
                      ),
                    ],
                  ),
                  FieldSet(
                    name: 'Measurements',
                    children: [
                      const IntegerField(
                        label: 'volume',
                        minimum: 0,
                        maximum: 100,
                        initialValue: 50,
                      ),
                      DateField(
                        label: 'launch date',
                        initialValue: Date(2026, 6, 15),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );

          var output = tester.terminalState.getText();
          expect(output, contains('[>] 1 Profile'));
          expect(output, contains('******'));
          expect(output, contains('(*) Email'));
          _expectStrictAsciiTerminal(tester);

          await _advanceOnePage(tester);
          // Move focus from the stepper to the date editor so Segment
          // Ledger's active-segment angle brackets are observable.
          await tester.sendTab();
          output = tester.terminalState.getText();
          expect(output, contains('[x] 1 Profile'));
          expect(output, contains('[>] 2 Measurements'));
          expect(output, contains('[-] [=====|-|--] 50 [+]'));
          expect(output, contains('<2026>-[06]-[15]'));
          _expectStrictAsciiTerminal(tester);
        },
      );
    });

    test('Unicode user text remains preserved while surrounding chrome stays strict ASCII', () async {
      await testNocterm(
        'integration strict output unicode user text',
        size: const Size(100, 36),
        (tester) async {
          const unicodeTitle = 'Réglages 雪';
          const unicodeInputLabel = 'nom 雪';
          const unicodeInputValue = 'héllo 雪';
          const unicodePasswordLabel = 'päss 雪';
          const unicodeSecret = 'sécret 雪';
          const unicodeChoiceLabel = 'choix 雪';
          const unicodeOption = 'café 雪';
          const unicodeDescription = 'crème — 雪';
          const unicodeReviewLabel = 'résumé 雪';
          const unicodeReviewValue = 'déjà vu — 雪';

          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: Column(
                children: [
                  SingleForm(
                    title: unicodeTitle,
                    structureTheme: SingleFormStructureTheme.modalFrame,
                    onSuccess: (values) {
                      submitted = values;
                      return null;
                    },
                    children: [
                      const TextInput(
                        label: unicodeInputLabel,
                        initialValue: unicodeInputValue,
                        width: 24,
                      ),
                      const PasswordInput(
                        label: unicodePasswordLabel,
                        initialValue: unicodeSecret,
                        width: 24,
                      ),
                      Select<String>(
                        label: unicodeChoiceLabel,
                        initialValue: 'cafe',
                        options: const [
                          ChoiceOption<String>(
                            value: 'cafe',
                            label: unicodeOption,
                            description: unicodeDescription,
                          ),
                        ],
                      ),
                    ],
                  ),
                  FormReview.fixed(
                    values: const {unicodeReviewLabel: unicodeReviewValue},
                  ),
                ],
              ),
            ),
          );

          final output = tester.terminalState.getText();
          for (final userText in [
            unicodeTitle,
            unicodeInputLabel,
            unicodeInputValue,
            unicodePasswordLabel,
            unicodeChoiceLabel,
            unicodeOption,
            unicodeDescription,
            unicodeReviewLabel,
            unicodeReviewValue,
          ]) {
            expect(output, contains(userText), reason: userText);
          }
          expect(output, isNot(contains(unicodeSecret)));
          _expectStrictAsciiTerminal(
            tester,
            preservedUserText: const [
              unicodeTitle,
              unicodeInputLabel,
              unicodeInputValue,
              unicodePasswordLabel,
              unicodeChoiceLabel,
              unicodeOption,
              unicodeDescription,
              unicodeReviewLabel,
              unicodeReviewValue,
            ],
          );

          await tester.sendTab();
          await tester.sendTab();
          await tester.sendTab();
          await tester.sendEnter();
          expect(submitted, {
            unicodeInputLabel: unicodeInputValue,
            unicodePasswordLabel: unicodeSecret,
            unicodeChoiceLabel: 'cafe',
          });
        },
      );
    });

    test('representative no-scope output remains Unicode compatibility mode and remains operable', () async {
      await testNocterm(
        'integration no-scope unicode compatibility',
        size: const Size(80, 36),
        (tester) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            Column(
              children: [
                SingleForm(
                  title: 'Compatibility',
                  structureTheme: SingleFormStructureTheme.modalFrame,
                  onSuccess: (values) {
                    submitted = values;
                    return null;
                  },
                  children: [
                    const TextInput(
                      label: 'name',
                      initialValue: 'Ada',
                      width: 18,
                    ),
                    Select<String>(
                      label: 'contact',
                      horizontal: true,
                      options: _strictContactOptions,
                      initialValue: 'email',
                    ),
                    ConfirmField(label: 'confirm', initialValue: 'yes'),
                    const PasswordInput(
                      label: 'password',
                      initialValue: 'secret',
                    ),
                  ],
                ),
                FormReview.fixed(
                  sensitiveLabels: const {'fixed secret'},
                  values: const {'fixed secret': 'token'},
                ),
              ],
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('╔'));
          expect(output, contains('┏'));
          expect(output, contains('(•) Email'));
          expect(output, contains('●'));
          expect(output, contains('••••••'));
          expect(output, contains('"fixed secret": "••••••••"'));

          await tester.enterText('x');
          await tester.sendTab();
          await tester.sendArrowRight();
          await tester.sendEnter();
          await tester.sendTab();
          await tester.sendKey(LogicalKey.keyN);
          await tester.sendTab();
          await tester.enterText('2');
          await tester.sendTab();
          await tester.sendEnter();

          expect(submitted, {
            'name': 'Adax',
            'contact': 'phone',
            'confirm': 'no',
            'password': 'secret2',
          });
        },
      );
    });

    test('validation pipeline chrome is strict ASCII while Unicode issue text and labels survive', () async {
      await testNocterm('integration strict validation user unicode', (
        tester,
      ) async {
        const unicodeLabel = 'courriel 雪';
        const unicodeMessage = 'adresse invalide — 雪';

        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemeProfile(
              skin: AsciiSkins.caretGate,
              shellTreatment: AsciiShellTreatment.triageConsole,
            ),
            child: SingleForm(
              validate: (_) => const ValidationFailure([
                ValidationIssue(label: unicodeLabel, message: unicodeMessage),
              ]),
              onSuccess: (_) => null,
              children: const [TextInput(label: unicodeLabel)],
            ),
          ),
        );

        await tester.sendTab();
        await tester.sendEnter();
        await _settleAsync(tester);

        final output = tester.terminalState.getText();
        expect(output, contains('[ 1 ISSUE ]'));
        expect(output, contains('- $unicodeLabel: $unicodeMessage'));
        expect(output, contains('< Focus $unicodeLabel >'));
        expect(output, isNot(contains('•')));
        _expectStrictAsciiTerminal(
          tester,
          preservedUserText: const [unicodeLabel, unicodeMessage],
        );
      });
    });
  });
}
