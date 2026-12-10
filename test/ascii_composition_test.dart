import 'package:nocterm/nocterm.dart' hide isEmpty;
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

const _contactOptions = [
  ChoiceOption<String>(value: 'email', label: 'Email'),
  ChoiceOption<String>(value: 'phone', label: 'Phone'),
  ChoiceOption<String>(value: 'letter', label: 'Letter'),
];

String _terminalLine(NoctermTester tester, int y, int width) {
  return tester.terminalState.getTextAt(0, y, length: width)!;
}

Future<void> _settleAsync(NoctermTester tester) async {
  await Future<void>.delayed(Duration.zero);
  await tester.pump();
}

void _expectPrintableAscii(String output, {String? reason}) {
  for (final rune in output.runes) {
    expect(
      rune == 0x0a || (rune >= 0x20 && rune <= 0x7e),
      isTrue,
      reason:
          reason ??
          'expected printable ASCII, found U+${rune.toRadixString(16)}',
    );
  }
}

void main() {
  group('ASCII composition acceptance', () {
    test(
      'nested scopes override only their own subtree with real control chrome',
      () async {
        await testNocterm('integration nested subtree scopes', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.caretGate,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const TextInput(
                    label: 'outer before',
                    width: 14,
                    standaloneFocused: false,
                  ),
                  AsciiThemeScope(
                    profile: AsciiThemePresets.softSlash,
                    child: const TextInput(
                      label: 'inner',
                      width: 14,
                      standaloneFocused: false,
                    ),
                  ),
                  const TextInput(
                    label: 'outer after',
                    width: 14,
                    standaloneFocused: false,
                  ),
                ],
              ),
            ),
          );

          expect(_terminalLine(tester, 1, 14), '<------------>');
          expect(_terminalLine(tester, 5, 14), '/------------\\');
          expect(_terminalLine(tester, 9, 14), '<------------>');
        });
      },
    );

    test(
      'a field-set body override stays isolated from paginated shell chrome',
      () async {
        await testNocterm('integration field-set scope isolation', (
          tester,
        ) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.caretGate,
              child: PaginatedForm(
                onSubmit: (_) {},
                fieldSets: [
                  const FieldSet(
                    name: 'Profile',
                    children: [TextInput(label: 'name', width: 16)],
                  ),
                  FieldSet(
                    name: 'Contact',
                    children: [
                      AsciiThemeScope(
                        profile: AsciiThemePresets.classicPlus,
                        child: const TextInput(label: 'email', width: 16),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );

          // The first body and the shell action both use the outer Caret Gate
          // profile before the nested body is mounted.
          expect(tester.terminalState.containsText('<==============>'), isTrue);
          expect(tester.terminalState.containsText('< Next > >'), isTrue);

          await tester.sendTab();
          await tester.sendEnter();

          final output = tester.terminalState.getText();
          // The nested body uses Classic Plus, while the surrounding shell and
          // submit action remain owned by the outer Caret Gate scope.
          expect(output, contains('+==============+'));
          expect(output, isNot(contains('<==============>')));
          expect(output, contains('< Submit >'));
          expect(output, isNot(contains('[ Submit ]')));
        });
      },
    );

    test('a non-default ordinary skin supplies neutral field chrome when composed with a shell treatment', () async {
      await testNocterm('integration ordinary skin shell composition', (
        tester,
      ) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemeProfile(
              skin: AsciiSkins.starConsole,
              shellTreatment: AsciiShellTreatment.stepRail,
            ),
            child: PaginatedForm(
              onSubmit: (_) {},
              fieldSets: [
                FieldSet(
                  name: 'Profile',
                  children: [
                    const TextInput(label: 'name', width: 16),
                    RadioList<String>(
                      label: 'contact',
                      options: _contactOptions,
                      initialValue: 'email',
                    ),
                  ],
                ),
                const FieldSet(
                  name: 'Review',
                  children: [TextInput(label: 'notes', width: 16)],
                ),
              ],
            ),
          ),
        );

        final output = tester.terminalState.getText();
        expect(output, contains('[>] 1 Profile'));
        // Star Console is the explicitly composed ordinary skin. Neutral
        // field chrome must not silently revert to Classic Plus merely
        // because Step Rail owns paginated shell progress.
        expect(output, contains('*==============*'));
        expect(output, contains('[*] Email'));
        expect(output, isNot(contains('(*) Email')));
      });
    });

    test('narrow component treatments use neutral ordinary chrome outside their strong-fit family', () async {
      await testNocterm('integration narrow component fallback', (
        tester,
      ) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemeProfile(
              skin: AsciiSkins.softSlash,
              componentTreatments: const [AsciiComponentTreatment.gaugeCluster],
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextInput(
                  label: 'name',
                  initialValue: 'Ada',
                  width: 16,
                  standaloneFocused: false,
                ),
                IntegerStepperField(
                  label: 'volume',
                  minimum: 0,
                  maximum: 100,
                  initialValue: 50,
                ),
              ],
            ),
          ),
        );

        final output = tester.terminalState.getText();
        // Gauge Cluster owns the bounded stepper, but the unrelated text
        // input keeps the composed ordinary Soft Slash skin rather than a
        // forced gauge metaphor.
        expect(output, contains('/--------------\\'));
        expect(output, contains('[-] [=====|-|--] 50 [+]'));
      });
    });

    test('unsupported rotating shell treatments fall back without inventing progress semantics', () async {
      for (final treatment in [
        AsciiShellTreatment.stepRail,
        AsciiShellTreatment.breadcrumbWizard,
        AsciiShellTreatment.kanbanConsole,
      ]) {
        await testNocterm(
          'integration rotating fallback ${treatment.name}',
          size: const Size(100, 28),
          (tester) async {
            await tester.pumpComponent(
              AsciiThemeScope(
                profile: AsciiThemeProfile(
                  skin: AsciiSkins.hashWall,
                  shellTreatment: treatment,
                ),
                child: RotatingForm(
                  structureTheme: RotatingFormStructureTheme.cardShell,
                  onSubmit: (_) {},
                  fieldSets: const [
                    FieldSet(
                      name: 'Alpha',
                      children: [TextInput(label: 'alpha value')],
                    ),
                    FieldSet(
                      name: 'Beta',
                      children: [TextInput(label: 'beta value')],
                    ),
                  ],
                ),
              ),
            );

            var output = tester.terminalState.getText();
            expect(output, contains('Alpha'));
            expect(output, contains('[ Beta ]'));
            expect(output, isNot(contains('Next form')));
            expect(output, isNot(contains('TODO')));
            expect(output, isNot(contains('DOING')));
            expect(output, isNot(contains('DONE')));
            expect(output, isNot(contains('1/2')));
            expect(output, isNot(contains('[>] 1 Alpha')));
            _expectPrintableAscii(
              output,
              reason: '${treatment.name} fallback emitted non-ASCII chrome',
            );

            final beta = tester.terminalState.findText('[ Beta ]').first;
            await tester.tap(beta.x + 2, beta.y);
            await tester.pump();
            output = tester.terminalState.getText();
            expect(output, contains('beta value'));
          },
        );
      }
    });

    test('glyph output is unchanged under two ambient color themes while colors stay ambient-owned', () async {
      final themeCases = [
        (base: TuiThemeData.dark, primary: const Color(0x102030)),
        (base: TuiThemeData.light, primary: const Color(0xa0b0c0)),
      ];
      final glyphOutputs = <String>[];

      for (final themeCase in themeCases) {
        await testNocterm(
          'integration ambient ${themeCase.base.brightness.name}',
          size: const Size(100, 30),
          (tester) async {
            final ambient = themeCase.base.copyWith(primary: themeCase.primary);
            await tester.pumpComponent(
              TuiTheme(
                data: ambient,
                child: AsciiThemeScope(
                  profile: AsciiThemeProfile(
                    skin: AsciiSkins.starConsole,
                    shellTreatment: AsciiShellTreatment.stepRail,
                  ),
                  child: PaginatedForm(
                    onSubmit: (_) {},
                    fieldSets: const [
                      FieldSet(
                        name: 'Profile',
                        children: [TextInput(label: 'name', width: 16)],
                      ),
                      FieldSet(
                        name: 'Review',
                        children: [TextInput(label: 'notes', width: 16)],
                      ),
                    ],
                  ),
                ),
              ),
            );

            final output = tester.terminalState.getText();
            expect(output, contains('[>] 1 Profile'));
            expect(output, contains('*==============*'));
            glyphOutputs.add(output);

            final rail = tester.terminalState.findText('[>] 1 Profile').first;
            final cell = tester.terminalState.getCellAt(rail.x, rail.y)!;
            expect(cell.style.color, themeCase.primary);
          },
        );
      }

      expect(glyphOutputs, hasLength(2));
      expect(
        glyphOutputs[0],
        glyphOutputs[1],
        reason: 'ASCII glyphs must be independent of the ambient color theme',
      );
    });

    test(
      'representative structural themes and width states remain operable',
      () async {
        await testNocterm(
          'integration ascii single compact modal',
          size: const Size(100, 30),
          (tester) async {
            Map<String, Object?>? submitted;
            await tester.pumpComponent(
              AsciiThemeScope(
                profile: AsciiThemePresets.twinRail,
                child: SingleForm(
                  title: 'Setup',
                  width: SingleFormWidth.compact,
                  structureTheme: SingleFormStructureTheme.modalFrame,
                  onSubmit: (values) => submitted = values,
                  children: const [TextInput(label: 'name')],
                ),
              ),
            );

            expect(tester.terminalState.containsText('Setup'), isTrue);
            await tester.enterText('Ada');
            await tester.sendTab();
            await tester.sendEnter();
            expect(submitted, {'name': 'Ada'});
            _expectPrintableAscii(tester.terminalState.getText());
          },
        );

        await testNocterm(
          'integration ascii paginated wide summary',
          size: const Size(100, 30),
          (tester) async {
            await tester.pumpComponent(
              AsciiThemeScope(
                profile: AsciiThemePresets.milestoneLine,
                child: PaginatedForm(
                  width: PaginatedFormWidth.wide,
                  structureTheme: PaginatedFormStructureTheme.summaryAside,
                  onSubmit: (_) {},
                  fieldSets: const [
                    FieldSet(
                      name: 'Profile',
                      children: [TextInput(label: 'name')],
                    ),
                    FieldSet(
                      name: 'Contact',
                      children: [TextInput(label: 'email')],
                    ),
                  ],
                ),
              ),
            );

            expect(tester.terminalState.containsText('Next >'), isTrue);
            await tester.sendTab();
            await tester.sendEnter();
            expect(
              tester.terminalState.containsText('Step 2/2: Contact'),
              isTrue,
            );
            _expectPrintableAscii(tester.terminalState.getText());
          },
        );

        await testNocterm(
          'integration ascii rotating full card',
          size: const Size(100, 30),
          (tester) async {
            await tester.pumpComponent(
              AsciiThemeScope(
                profile: AsciiThemePresets.classicPlus,
                child: RotatingForm(
                  width: RotatingFormWidth.full,
                  structureTheme: RotatingFormStructureTheme.cardShell,
                  onSubmit: (_) {},
                  fieldSets: const [
                    FieldSet(
                      name: 'Alpha',
                      children: [TextInput(label: 'alpha value')],
                    ),
                    FieldSet(
                      name: 'Beta',
                      children: [TextInput(label: 'beta value')],
                    ),
                  ],
                ),
              ),
            );

            final beta = tester.terminalState.findText('[ Beta ]').first;
            await tester.tap(beta.x + 2, beta.y);
            await tester.pump();
            expect(tester.terminalState.containsText('beta value'), isTrue);
            _expectPrintableAscii(tester.terminalState.getText());
          },
        );
      },
    );

    test(
      'representative keyboard contracts survive under a universal skin',
      () async {
        await testNocterm('integration universal keyboard contract', (
          tester,
        ) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: SingleForm(
                onSubmit: (values) => submitted = values,
                children: [
                  const TextInput(label: 'name'),
                  const IntegerStepperField(label: 'count', initialValue: 1),
                  RadioList<String>(
                    label: 'contact',
                    horizontal: true,
                    options: _contactOptions,
                  ),
                  const YesNoField(label: 'confirm'),
                ],
              ),
            ),
          );

          await tester.enterText('Ada');
          await tester.sendTab();
          await tester.sendArrowUp();
          await tester.sendTab();
          await tester.sendArrowRight();
          await tester.sendEnter();
          await tester.sendTab();
          await tester.sendKey(LogicalKey.keyY);
          await tester.sendTab();
          await tester.sendEnter();

          expect(submitted, {
            'name': 'Ada',
            'count': 2,
            'contact': 'phone',
            'confirm': true,
          });
          expect(submitted!.keys.toList(), [
            'name',
            'count',
            'contact',
            'confirm',
          ]);
        });
      },
    );

    test(
      'representative keyboard contracts survive under a narrow treatment',
      () async {
        await testNocterm('integration narrow keyboard contract', (
          tester,
        ) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.radioDial,
              child: SingleForm(
                onSubmit: (values) => submitted = values,
                children: [
                  RadioList<String>(
                    label: 'contact',
                    horizontal: true,
                    options: _contactOptions,
                  ),
                  const YesNoField(label: 'confirm'),
                ],
              ),
            ),
          );

          final radio = tester.findState<RadioListState<String>>();
          final yesNo = tester.findState<YesNoFieldState>();

          await tester.sendArrowRight();
          expect(radio.value, isNull);
          await tester.sendEnter();
          expect(radio.value, 'phone');
          expect(tester.terminalState.containsText('^'), isTrue);

          await tester.sendTab();
          await tester.sendArrowRight();
          expect(yesNo.value, isNull);
          await tester.sendEnter();
          expect(yesNo.value, isFalse);
          await tester.sendKey(LogicalKey.keyY);
          expect(yesNo.value, isTrue);

          await tester.sendTab();
          await tester.sendEnter();
          expect(submitted, {'contact': 'phone', 'confirm': true});
        });
      },
    );

    test('review validation and submission workflow preserve callback order retry masks bullets and focus actions', () async {
      await testNocterm(
        'integration workflow invariants',
        size: const Size(100, 36),
        (tester) async {
          final events = <String>[];
          final submissionKeyOrders = <List<String>>[];
          var operationCalls = 0;

          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemeProfile(
                skin: AsciiSkins.caretGate,
                shellTreatment: AsciiShellTreatment.reviewSpine,
              ),
              child: SubmissionWorkflow<Map<String, Object?>, String, String>(
                validate: (values) {
                  submissionKeyOrders.add(values.keys.toList());
                  final email = (values['email'] as String?) ?? '';
                  events.add('validate:$email');
                  if (!email.contains('@')) {
                    return ValidationFailure<String>(const [
                      ValidationIssue(
                        label: 'email',
                        message: 'Enter a valid email',
                      ),
                    ]);
                  }
                  return ValidationSuccess(email);
                },
                // Reactive feedback must never perform the downstream operation.
                feedbackValidator: (_) =>
                    const ValidationSuccess<String>('feedback-only'),
                operation: (validated) {
                  operationCalls++;
                  events.add('operation:$validated');
                  if (operationCalls == 1) {
                    throw StateError('offline');
                  }
                  return 'saved:$validated';
                },
                successBuilder: (context, result, reset) =>
                    Text('Success: $result'),
                builder: (submit, formController, isBusy) => PaginatedForm(
                  controller: formController,
                  onSubmit: submit,
                  fieldSets: const [
                    FieldSet(
                      name: 'Identity',
                      children: [
                        TextInput(label: 'email'),
                        PasswordInput(
                          label: 'password',
                          initialValue: 'secret',
                        ),
                      ],
                    ),
                    FieldSet(
                      name: 'Review',
                      ownsSubmitAction: true,
                      children: [
                        FormReview(
                          fieldSetEditing: true,
                          submitLabel: 'Finish',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );

          await tester.enterText('bad');
          await tester.sendTab();
          await tester.sendTab();
          await tester.sendEnter();
          expect(tester.terminalState.containsText('Step 2/2: Review'), isTrue);

          expect(tester.terminalState.containsText('< Finish >'), isTrue);
          // Form actions are keyboard-owned: the first review focus stop is
          // the field-set Edit action, so one Tab reaches Finish.
          await tester.sendTab();
          await tester.sendEnter();
          await _settleAsync(tester);

          var output = tester.terminalState.getText();
          expect(events, ['validate:bad']);
          expect(submissionKeyOrders, [
            ['email', 'password'],
          ]);
          expect(output, contains('- email: Enter a valid email'));
          expect(output, contains('< Focus email >'));
          expect(RegExp(r'password\s+\| \*{8}').hasMatch(output), isTrue);
          expect(output, isNot(contains('•')));
          expect(output, isNot(contains('secret')));

          final focus = tester.terminalState.findText('< Focus email >').first;
          await tester.tap(focus.x + 2, focus.y);
          await tester.pump();
          expect(
            tester.terminalState.containsText('Step 1/2: Identity'),
            isTrue,
          );

          await tester.enterText('@example.com');
          await _settleAsync(tester);
          // Successful reactive feedback is presentation-only; it must not run
          // the operation or accept the submission by itself.
          expect(events, ['validate:bad']);

          await tester.sendTab();
          await tester.sendTab();
          await tester.sendEnter();
          expect(tester.terminalState.containsText('< Finish >'), isTrue);
          await tester.sendTab();
          await tester.sendEnter();
          await _settleAsync(tester);

          output = tester.terminalState.getText();
          expect(events, [
            'validate:bad',
            'validate:bad@example.com',
            'operation:bad@example.com',
          ]);
          expect(output, contains('offline'));
          expect(output, contains('< Retry >'));

          final retry = tester.terminalState.findText('< Retry >').first;
          await tester.tap(retry.x + 2, retry.y);
          await tester.pump();
          await _settleAsync(tester);

          output = tester.terminalState.getText();
          expect(events, [
            'validate:bad',
            'validate:bad@example.com',
            'operation:bad@example.com',
            'operation:bad@example.com',
          ]);
          expect(output, contains('Success: saved:bad@example.com'));
          expect(submissionKeyOrders, [
            ['email', 'password'],
            ['email', 'password'],
          ]);
        },
      );
    });
  });
}
