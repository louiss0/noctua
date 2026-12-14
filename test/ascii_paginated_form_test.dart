import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

import 'test_fields.dart';

/// A three-step paginated form used across treatment tests. The names are
/// deliberately the spec's normative step names so breadcrumb, rail, and
/// milestone expectations can be compared with the catalog visuals.
PaginatedForm treatmentForm({
  SubmissionSuccessHandler<Map<String, Object?>>? onSuccess,
  PaginatedFormStructureTheme structureTheme =
      PaginatedFormStructureTheme.minimal,
  PaginatedFormWidth width = PaginatedFormWidth.full,
}) {
  return PaginatedForm(
    width: width,
    structureTheme: structureTheme,
    onSuccess: onSuccess ?? (_) => null,
    fieldSets: const [
      FieldSet(
        name: 'Profile',
        children: [TestTextField(label: 'name')],
      ),
      FieldSet(
        name: 'Contact',
        children: [TestTextField(label: 'email')],
      ),
      FieldSet(
        name: 'Review',
        children: [TestTextField(label: 'notes')],
      ),
    ],
  );
}

/// Pumps [form] inside an [AsciiThemeScope] with [profile].
Future<void> pumpAsciiForm(
  NoctermTester tester,
  PaginatedForm form,
  AsciiThemeProfile profile,
) {
  return tester.pumpComponent(AsciiThemeScope(profile: profile, child: form));
}

/// Advances one field set through navigation-mode structural movement.
/// Unlike tabbing to the Next action, this is independent of how many
/// actions are focusable on the active set (Back appears from the second
/// field set on).
Future<void> advanceOnePage(NoctermTester tester) async {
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

/// Asserts every rune in [text] is printable ASCII or whitespace.
void expectStrictAscii(String text, {String? reason}) {
  for (final rune in text.runes) {
    expect(
      rune,
      lessThanOrEqualTo(0x7e),
      reason: reason ?? 'expected strict ASCII output',
    );
  }
}

void main() {
  group('no-scope compatibility', () {
    test('paginated chrome stays Unicode without an ASCII scope', () async {
      await testNocterm('paginated unicode compatibility', (tester) async {
        await tester.pumpComponent(
          treatmentForm(
            structureTheme: PaginatedFormStructureTheme.stepperHeader,
          ),
        );

        // The exact Unicode meter asserted by pre-existing layout tests.
        expect(tester.terminalState.containsText('█░░ 1/3'), isTrue);
        expect(tester.terminalState.containsText(' ─ '), isTrue);
      });
    });

    test('summary aside markers stay Unicode without an ASCII scope', () async {
      await testNocterm('paginated unicode summary compatibility', (
        tester,
      ) async {
        await tester.pumpComponent(
          treatmentForm(
            structureTheme: PaginatedFormStructureTheme.summaryAside,
          ),
        );

        expect(tester.terminalState.containsText('● Profile'), isTrue);
        expect(tester.terminalState.containsText('○ Contact'), isTrue);
      });
    });
  });

  group('strict-ASCII shell chrome', () {
    test(
      'progress meter uses skin glyphs and updates while navigating',
      () async {
        await testNocterm('ascii meter', (tester) async {
          await pumpAsciiForm(
            tester,
            treatmentForm(
              structureTheme: PaginatedFormStructureTheme.stepperHeader,
            ),
            AsciiThemePresets.classicPlus,
          );

          expect(tester.terminalState.containsText('#-- 1/3'), isTrue);
          expect(tester.terminalState.containsText('█'), isFalse);

          await advanceOnePage(tester);
          expect(tester.terminalState.containsText('##- 2/3'), isTrue);

          await advanceOnePage(tester);
          expect(tester.terminalState.containsText('### 3/3'), isTrue);
        });
      },
    );

    test(
      'summary aside uses ASCII step markers that update with navigation',
      () async {
        await testNocterm('ascii summary steps', (tester) async {
          await pumpAsciiForm(
            tester,
            treatmentForm(
              structureTheme: PaginatedFormStructureTheme.summaryAside,
            ),
            AsciiThemePresets.classicPlus,
          );

          expect(tester.terminalState.containsText('[>] Profile'), isTrue);
          expect(tester.terminalState.containsText('[ ] Contact'), isTrue);
          expect(tester.terminalState.containsText('●'), isFalse);

          await advanceOnePage(tester);
          expect(tester.terminalState.containsText('[x] Profile'), isTrue);
          expect(tester.terminalState.containsText('[>] Contact'), isTrue);
        });
      },
    );

    test('stepper connector is ASCII and node frames avoid Unicode', () async {
      await testNocterm('ascii stepper connector', (tester) async {
        await pumpAsciiForm(
          tester,
          treatmentForm(
            structureTheme: PaginatedFormStructureTheme.stepperHeader,
          ),
          AsciiThemePresets.classicPlus,
        );

        expect(tester.terminalState.containsText(' - '), isTrue);
        expect(tester.terminalState.containsText('─'), isFalse);
        expect(tester.terminalState.containsText('╭'), isFalse);
      });
    });

    test('card shell frame is strict ASCII', () async {
      await testNocterm('ascii card shell', size: const Size(100, 30), (
        tester,
      ) async {
        await pumpAsciiForm(
          tester,
          treatmentForm(structureTheme: PaginatedFormStructureTheme.cardShell),
          AsciiThemePresets.classicPlus,
        );

        final output = tester.terminalState.getText();
        expect(output.contains('╭'), isFalse);
        expect(output.contains('╰'), isFalse);
        expect(output.contains('─'), isFalse);
        expect(tester.terminalState.containsText('Step 1/3: Profile'), isTrue);
      });
    });

    test('modal frame uses ASCII frame glyphs with the step title', () async {
      await testNocterm('ascii modal frame', size: const Size(100, 30), (
        tester,
      ) async {
        await pumpAsciiForm(
          tester,
          treatmentForm(structureTheme: PaginatedFormStructureTheme.modalFrame),
          AsciiThemePresets.classicPlus,
        );

        final output = tester.terminalState.getText();
        expect(output.contains('╔'), isFalse);
        expect(output.contains('═'), isFalse);
        expect(tester.terminalState.containsText('STEP 1/3'), isTrue);
      });
    });

    test('action chrome uses the skin delimiters', () async {
      await testNocterm('ascii action delimiters', (tester) async {
        await pumpAsciiForm(
          tester,
          treatmentForm(),
          AsciiThemePresets.bracketEngine,
        );

        expect(tester.terminalState.containsText('[[ Next > ]]'), isTrue);
      });
    });
  });

  group('Step Rail', () {
    test(
      'renders done/current/upcoming rail rows and updates while navigating',
      () async {
        await testNocterm('ascii step rail', size: const Size(100, 30), (
          tester,
        ) async {
          await pumpAsciiForm(
            tester,
            treatmentForm(),
            AsciiThemePresets.stepRail,
          );

          expect(tester.terminalState.containsText('[>] 1 Profile'), isTrue);
          expect(tester.terminalState.containsText('[ ] 2 Contact'), isTrue);
          expect(tester.terminalState.containsText('[ ] 3 Review'), isTrue);

          await advanceOnePage(tester);
          expect(tester.terminalState.containsText('[x] 1 Profile'), isTrue);
          expect(tester.terminalState.containsText('[>] 2 Contact'), isTrue);
          expect(tester.terminalState.containsText('[ ] 3 Review'), isTrue);

          await advanceOnePage(tester);
          expect(tester.terminalState.containsText('[x] 2 Contact'), isTrue);
          expect(tester.terminalState.containsText('[>] 3 Review'), isTrue);
        });
      },
    );

    test('rail chrome remains strict ASCII', () async {
      await testNocterm(
        'ascii step rail strictness',
        size: const Size(100, 30),
        (tester) async {
          await pumpAsciiForm(
            tester,
            treatmentForm(),
            AsciiThemePresets.stepRail,
          );

          expectStrictAscii(tester.terminalState.getText());
        },
      );
    });
  });

  group('Breadcrumb Wizard', () {
    test(
      'renders the breadcrumb readout and updates while navigating',
      () async {
        await testNocterm('ascii breadcrumb', (tester) async {
          await pumpAsciiForm(
            tester,
            treatmentForm(),
            AsciiThemePresets.breadcrumbWizard,
          );

          expect(
            tester.terminalState.containsText('[Profile] > Contact > Review'),
            isTrue,
          );

          await advanceOnePage(tester);
          expect(
            tester.terminalState.containsText(
              '[x] Profile > [Contact] > Review',
            ),
            isTrue,
          );

          await advanceOnePage(tester);
          expect(
            tester.terminalState.containsText(
              '[x] Profile > [x] Contact > [Review]',
            ),
            isTrue,
          );
        });
      },
    );

    test(
      'replaces the stepper node row in the stepper header structure',
      () async {
        await testNocterm('ascii breadcrumb stepper header', (tester) async {
          await pumpAsciiForm(
            tester,
            treatmentForm(
              structureTheme: PaginatedFormStructureTheme.stepperHeader,
            ),
            AsciiThemePresets.breadcrumbWizard,
          );

          expect(
            tester.terminalState.containsText('[Profile] > Contact > Review'),
            isTrue,
          );
        });
      },
    );
  });

  group('Milestone Line', () {
    test(
      'renders a compact stepper readout and updates while navigating',
      () async {
        await testNocterm('ascii milestone', (tester) async {
          await pumpAsciiForm(
            tester,
            treatmentForm(
              structureTheme: PaginatedFormStructureTheme.stepperHeader,
            ),
            AsciiThemePresets.milestoneLine,
          );

          expect(
            tester.terminalState.containsText('[>]----[ ]----[ ] 1/3'),
            isTrue,
          );

          await advanceOnePage(tester);
          expect(
            tester.terminalState.containsText('[x]----[>]----[ ] 2/3'),
            isTrue,
          );

          await advanceOnePage(tester);
          expect(
            tester.terminalState.containsText('[x]----[x]----[>] 3/3'),
            isTrue,
          );
        });
      },
    );

    test(
      'serves as the compact stepper header in the stepper structure',
      () async {
        await testNocterm('ascii milestone stepper header', (tester) async {
          await pumpAsciiForm(
            tester,
            treatmentForm(
              structureTheme: PaginatedFormStructureTheme.stepperHeader,
            ),
            AsciiThemePresets.milestoneLine,
          );

          expect(
            tester.terminalState.containsText('[>]----[ ]----[ ] 1/3'),
            isTrue,
          );
          // The framed node cards are replaced by the milestone line.
          expect(tester.terminalState.containsText('1 Profile'), isFalse);
        });
      },
    );
  });

  group('Mission Control', () {
    test(
      'renders module headings and T-counters that update while navigating',
      () async {
        // inverseBands honestly exposes both surfaces Mission Control owns:
        // the band header readout (module heading) and the bottom-bar meter
        // (positional counter).
        await testNocterm('ascii mission control', size: const Size(100, 30), (
          tester,
        ) async {
          await pumpAsciiForm(
            tester,
            treatmentForm(
              structureTheme: PaginatedFormStructureTheme.inverseBands,
            ),
            AsciiThemePresets.missionControl,
          );

          expect(tester.terminalState.containsText('Profile MODULE'), isTrue);
          expect(tester.terminalState.containsText('T-1/3'), isTrue);
          expect(tester.terminalState.containsText('Step 1/3:'), isFalse);

          await advanceOnePage(tester);
          expect(tester.terminalState.containsText('Contact MODULE'), isTrue);
          expect(tester.terminalState.containsText('T-2/3'), isTrue);
        });
      },
    );

    test(
      'does not uppercase or rewrite user-supplied field set names',
      () async {
        await testNocterm('ascii mission control name preservation', (
          tester,
        ) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.missionControl,
              child: PaginatedForm(
                onSuccess: (_) => null,
                fieldSets: const [
                  FieldSet(
                    name: 'lower case name',
                    children: [TestTextField(label: 'name')],
                  ),
                  FieldSet(
                    name: 'Second',
                    children: [TestTextField(label: 'email')],
                  ),
                ],
              ),
            ),
          );

          expect(
            tester.terminalState.containsText('lower case name MODULE'),
            isTrue,
          );
          expect(tester.terminalState.containsText('LOWER CASE NAME'), isFalse);
        });
      },
    );
  });

  group('Kanban Console', () {
    test(
      'maps done/current/upcoming field sets to honest stage readouts',
      () async {
        await testNocterm('ascii kanban', (tester) async {
          await pumpAsciiForm(
            tester,
            treatmentForm(),
            AsciiThemePresets.kanbanConsole,
          );

          expect(
            tester.terminalState.containsText('DOING: [ Profile ]'),
            isTrue,
          );
          expect(tester.terminalState.containsText('[ Contact ]'), isTrue);
          expect(tester.terminalState.containsText('[ Review ]'), isTrue);

          await advanceOnePage(tester);
          expect(
            tester.terminalState.containsText('DOING: [ Contact ]'),
            isTrue,
          );
          expect(
            tester.terminalState.containsText('DONE: [ Profile ]'),
            isTrue,
          );

          await advanceOnePage(tester);
          expect(
            tester.terminalState.containsText('DOING: [ Review ]'),
            isTrue,
          );
        });
      },
    );
  });

  group('Night Owl', () {
    test('brands the modal frame title surface', () async {
      await testNocterm('ascii night owl modal', size: const Size(100, 30), (
        tester,
      ) async {
        await pumpAsciiForm(
          tester,
          treatmentForm(structureTheme: PaginatedFormStructureTheme.modalFrame),
          AsciiThemePresets.nightOwl,
        );

        expect(tester.terminalState.containsText('(o o) NOCTUA'), isTrue);
      });
    });

    test(
      'brands the existing header row without inventing a new surface',
      () async {
        await testNocterm('ascii night owl minimal', (tester) async {
          await pumpAsciiForm(
            tester,
            treatmentForm(),
            AsciiThemePresets.nightOwl,
          );

          expect(
            tester.terminalState.containsText('(o o) Step 1/3: Profile'),
            isTrue,
          );
        });
      },
    );

    test(
      'does not brand the stepper header structure which has no title surface',
      () async {
        await testNocterm('ascii night owl stepper fallback', (tester) async {
          await pumpAsciiForm(
            tester,
            treatmentForm(
              structureTheme: PaginatedFormStructureTheme.stepperHeader,
            ),
            AsciiThemePresets.nightOwl,
          );

          expect(tester.terminalState.containsText('(o o)'), isFalse);
        });
      },
    );
  });

  group('unsupported treatment fallbacks', () {
    for (final treatment in [
      AsciiShellTreatment.packetTracker,
      AsciiShellTreatment.pipelineRunner,
      AsciiShellTreatment.reviewSpine,
      AsciiShellTreatment.triageConsole,
    ]) {
      test(
        '${treatment.name} falls back to neutral ASCII shell chrome',
        () async {
          await testNocterm(
            'ascii fallback ${treatment.name}',
            size: const Size(100, 30),
            (tester) async {
              await pumpAsciiForm(
                tester,
                treatmentForm(
                  structureTheme: PaginatedFormStructureTheme.inverseBands,
                ),
                AsciiThemeProfile(
                  skin: AsciiSkins.classicPlus,
                  shellTreatment: treatment,
                ),
              );

              // Neutral chrome: skin meter and header readout, no fabricated
              // pipeline/packet/review/triage metaphor text.
              expect(tester.terminalState.containsText('#-- 1/3'), isTrue);
              expect(
                tester.terminalState.containsText('Step 1/3: Profile'),
                isTrue,
              );
              expect(tester.terminalState.containsText('ACK'), isFalse);
              expect(tester.terminalState.containsText('=>'), isFalse);
              expect(tester.terminalState.containsText('SIGNATURE'), isFalse);
              expect(tester.terminalState.containsText('ISSUES'), isFalse);

              // The form still navigates.
              await advanceOnePage(tester);
              expect(
                tester.terminalState.containsText('Step 2/3: Contact'),
                isTrue,
              );
            },
          );
        },
      );
    }
  });

  group('structural themes and widths remain operable', () {
    test(
      'every structural theme renders and navigates under Step Rail',
      () async {
        for (final structureTheme in PaginatedFormStructureTheme.values) {
          await testNocterm(
            'ascii step rail ${structureTheme.name}',
            size: const Size(100, 30),
            (tester) async {
              await pumpAsciiForm(
                tester,
                treatmentForm(structureTheme: structureTheme),
                AsciiThemePresets.stepRail,
              );

              expect(
                tester.terminalState.containsText('[>] 1 Profile'),
                isTrue,
                reason: structureTheme.name,
              );
              expect(
                tester.terminalState.containsText('Next >'),
                isTrue,
                reason: structureTheme.name,
              );

              await advanceOnePage(tester);
              expect(
                tester.terminalState.containsText('[x] 1 Profile'),
                isTrue,
                reason: structureTheme.name,
              );
            },
          );
        }
      },
    );

    test('width states remain operable with ASCII treatments', () async {
      for (final width in PaginatedFormWidth.values) {
        await testNocterm(
          'ascii width ${width.name}',
          size: const Size(100, 30),
          (tester) async {
            await pumpAsciiForm(
              tester,
              treatmentForm(width: width),
              AsciiThemePresets.stepRail,
            );

            expect(
              tester.terminalState.containsText('[>] 1 Profile'),
              isTrue,
              reason: width.name,
            );
            await advanceOnePage(tester);
            expect(
              tester.terminalState.containsText('[>] 2 Contact'),
              isTrue,
              reason: width.name,
            );
          },
        );
      }
    });

    test(
      'every structural theme renders strict ASCII chrome under a plain skin',
      () async {
        for (final structureTheme in PaginatedFormStructureTheme.values) {
          await testNocterm(
            'ascii strict ${structureTheme.name}',
            size: const Size(100, 30),
            (tester) async {
              await pumpAsciiForm(
                tester,
                treatmentForm(structureTheme: structureTheme),
                AsciiThemePresets.classicPlus,
              );

              expectStrictAscii(
                tester.terminalState.getText(),
                reason: '${structureTheme.name} emitted non-ASCII chrome',
              );
            },
          );
        }
      },
    );
  });

  group('interaction regression', () {
    test(
      'state retention, navigation, and submission survive ASCII theming',
      () async {
        await testNocterm('ascii paginated interaction', (tester) async {
          Map<String, Object?>? submitted;
          await pumpAsciiForm(
            tester,
            PaginatedForm(
              onSuccess: (values) {
                submitted = values;
                return null;
              },
              fieldSets: const [
                FieldSet(
                  name: 'Identity',
                  children: [
                    TestTextField(label: 'name'),
                    TestCounterField(label: 'age', initialValue: 18),
                  ],
                ),
                FieldSet(
                  name: 'Contact',
                  children: [TestTextField(label: 'email')],
                ),
              ],
            ),
            AsciiThemePresets.stepRail,
          );

          await tester.enterText('Ada');
          await tester.sendTab();
          await tester.sendArrowUp();
          await tester.sendTab();
          await tester.sendEnter();
          expect(
            tester.terminalState.containsText('Step 2/2: Contact'),
            isTrue,
          );

          await tester.enterText('ada@example.com');

          await tester.sendTab();
          await tester.sendEnter();
          expect(
            tester.terminalState.containsText('Step 1/2: Identity'),
            isTrue,
          );
          expect(tester.terminalState.containsText('"Ada"'), isTrue);
          expect(tester.terminalState.containsText('< 19 >'), isTrue);

          await tester.sendTab();
          await tester.sendTab();
          await tester.sendEnter();
          expect(
            tester.terminalState.containsText('Step 2/2: Contact'),
            isTrue,
          );

          await tester.sendTab();
          await tester.sendTab();
          await tester.sendEnter();
          expect(submitted, {
            'name': 'Ada',
            'age': 19,
            'email': 'ada@example.com',
          });
          expect(submitted!.keys.toList(), ['name', 'age', 'email']);
        });
      },
    );

    test('back stays unavailable on the first field set', () async {
      await testNocterm('ascii back availability', (tester) async {
        await pumpAsciiForm(
          tester,
          treatmentForm(),
          AsciiThemePresets.classicPlus,
        );
        expect(tester.terminalState.containsText('< Back'), isFalse);

        await advanceOnePage(tester);
        expect(tester.terminalState.containsText('< Back'), isTrue);
      });
    });

    test(
      'shell submit is suppressed when the active field set owns submit',
      () async {
        await testNocterm('ascii submit ownership', (tester) async {
          Map<String, Object?>? submitted;
          await pumpAsciiForm(
            tester,
            PaginatedForm(
              onSuccess: (values) {
                submitted = values;
                return null;
              },
              fieldSets: const [
                FieldSet(
                  name: 'Only',
                  children: [TestTextField(label: 'name')],
                ),
                FieldSet(
                  name: 'Review',
                  ownsSubmitAction: true,
                  children: [
                    TestTextField(label: 'notes'),
                    FormSubmitAction(label: 'Confirm'),
                  ],
                ),
              ],
            ),
            AsciiThemePresets.classicPlus,
          );

          // The first field set has a single field, so one tab reaches the Next action.
          await tester.sendTab();
          await tester.sendEnter();
          // Shell Submit is suppressed; the body-owned action is visible.
          expect(tester.terminalState.containsText('[ Submit ]'), isFalse);
          expect(tester.terminalState.containsText('[ Confirm ]'), isTrue);

          // notes -> Confirm; activate it.
          await tester.sendTab();
          await tester.sendEnter();
          expect(submitted, isNotNull);
          expect(submitted!.keys.toList(), ['name', 'notes']);
        });
      },
    );

    test(
      'navigation mode structural movement still changes field sets',
      () async {
        await testNocterm('ascii navigation mode', (tester) async {
          await pumpAsciiForm(
            tester,
            treatmentForm(),
            AsciiThemePresets.stepRail,
          );

          // Ctrl+X enters navigation mode; Right moves structurally.
          await tester.sendKeyEvent(
            const KeyboardEvent(
              logicalKey: LogicalKey.keyX,
              modifiers: ModifierKeys(ctrl: true),
            ),
          );
          await tester.sendArrowRight();
          expect(tester.terminalState.containsText('[x] 1 Profile'), isTrue);
          expect(tester.terminalState.containsText('[>] 2 Contact'), isTrue);

          // Escape exits navigation mode.
          await tester.sendKey(LogicalKey.escape);
        });
      },
    );

    test('generated help still opens and uses ASCII punctuation', () async {
      await testNocterm('ascii generated help', (tester) async {
        await pumpAsciiForm(
          tester,
          treatmentForm(),
          AsciiThemePresets.classicPlus,
        );

        await tester.sendKey(LogicalKey.f1);
        expect(tester.terminalState.containsText('Form help'), isTrue);
        expect(
          tester.terminalState.containsText('name - TestTextField'),
          isTrue,
        );
        expect(tester.terminalState.containsText('—'), isFalse);
        expect(tester.terminalState.containsText('[ Close ]'), isTrue);
      });
    });
  });

  group('strict ASCII output and user text preservation', () {
    test('controlled ASCII user text yields a fully ASCII terminal', () async {
      await testNocterm('ascii strict scan', size: const Size(100, 30), (
        tester,
      ) async {
        await pumpAsciiForm(
          tester,
          treatmentForm(structureTheme: PaginatedFormStructureTheme.cardShell),
          AsciiThemePresets.stepRail,
        );

        expectStrictAscii(tester.terminalState.getText());
      });
    });

    test(
      'user-supplied Unicode names and input text are never rewritten',
      () async {
        await testNocterm('ascii unicode preservation', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.stepRail,
              child: PaginatedForm(
                onSuccess: (_) => null,
                fieldSets: const [
                  FieldSet(
                    name: 'Profilé 雪',
                    children: [
                      TestTextField(label: 'name', initialValue: 'héllo 雪'),
                    ],
                  ),
                  FieldSet(
                    name: 'Contact',
                    children: [TestTextField(label: 'email')],
                  ),
                ],
              ),
            ),
          );

          expect(tester.terminalState.containsText('Profilé 雪'), isTrue);
          expect(tester.terminalState.containsText('héllo 雪'), isTrue);

          final withoutUserText = tester.terminalState
              .getText()
              .replaceAll('Profilé 雪', '')
              .replaceAll('héllo 雪', '');
          expectStrictAscii(
            withoutUserText,
            reason: 'Noctua-owned chrome emitted non-ASCII runes',
          );
        });
      },
    );
  });

  group('color independence', () {
    test(
      'rail colors come from the ambient theme under two different palettes',
      () async {
        for (final primary in [const Color(0x102030), const Color(0xa0b0c0)]) {
          await testNocterm(
            'ascii rail color $primary',
            size: const Size(100, 30),
            (tester) async {
              final themeData = TuiThemeData.dark.copyWith(primary: primary);
              await tester.pumpComponent(
                TuiTheme(
                  data: themeData,
                  child: AsciiThemeScope(
                    profile: AsciiThemePresets.stepRail,
                    child: treatmentForm(),
                  ),
                ),
              );

              final match = tester.terminalState
                  .findText('[>] 1 Profile')
                  .first;
              final cell = tester.terminalState.getCellAt(match.x, match.y)!;
              expect(cell.style.color, primary);
            },
          );
        }
      },
    );

    test('the same treatment renders identical glyphs under dark and light ambient themes', () async {
      for (final brightness in [TuiThemeData.dark, TuiThemeData.light]) {
        await testNocterm(
          'ascii glyph stability ${brightness.brightness.name}',
          size: const Size(100, 30),
          (tester) async {
            await tester.pumpComponent(
              TuiTheme(
                data: brightness,
                child: AsciiThemeScope(
                  profile: AsciiThemePresets.milestoneLine,
                  child: treatmentForm(
                    structureTheme: PaginatedFormStructureTheme.stepperHeader,
                  ),
                ),
              ),
            );

            expect(
              tester.terminalState.containsText('[>]----[ ]----[ ] 1/3'),
              isTrue,
              reason: brightness.brightness.name,
            );
          },
        );
      }
    });
  });

  group('nested scopes', () {
    test(
      'a field-set-body nested scope never leaks into shell chrome',
      () async {
        await testNocterm('ascii nested scope boundary', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.caretGate,
              child: PaginatedForm(
                onSuccess: (_) => null,
                fieldSets: [
                  const FieldSet(
                    name: 'Profile',
                    children: [TestTextField(label: 'name')],
                  ),
                  FieldSet(
                    name: 'Contact',
                    children: [
                      AsciiThemeScope(
                        profile: AsciiThemePresets.classicPlus,
                        child: const TestTextField(label: 'email'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );

          // The shell resolves the outer scope: Caret Gate delimiters.
          expect(tester.terminalState.containsText('< Next > >'), isTrue);

          // Advancing keeps shell chrome on the outer profile even while the
          // active field set body carries a nested Classic Plus scope. The
          // final field set shows the shell submit with Caret Gate delimiters.
          await advanceOnePage(tester);
          expect(tester.terminalState.containsText('< Submit >'), isTrue);
          expect(tester.terminalState.containsText('[ Submit ]'), isFalse);
        });
      },
    );
  });
}
