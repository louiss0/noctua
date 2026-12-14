import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

import 'test_fields.dart';

const _shiftTab = KeyboardEvent(
  logicalKey: LogicalKey.tab,
  modifiers: ModifierKeys(shift: true),
);

/// A committed switch takes one extra frame: the outgoing form detaches
/// from the shared controller, then the incoming form mounts and takes
/// focus on the following frame.
Future<void> settleSwitch(NoctermTester tester) => tester.pump();

/// From the first field, one Shift+Tab reaches the nearest preceding name
/// action. Because name actions are registered in selector order before the
/// body, that is the last visible name in the fixed field-set sequence.
Future<void> focusLastNameAction(NoctermTester tester) async {
  await tester.sendKeyEvent(_shiftTab);
}

RotatingForm rotatingFixture(
  SubmissionSuccessHandler<RotatingFormSubmission> onSuccess, {
  RotatingFormStructureTheme structureTheme =
      RotatingFormStructureTheme.minimal,
  RotatingFormWidth width = RotatingFormWidth.full,
  List<FieldSet>? fieldSets,
  bool rotationEnabled = true,
  String submitLabel = 'Submit',
  void Function(RotatingFormChange)? onFormChanged,
}) {
  return RotatingForm(
    onSuccess: onSuccess,
    structureTheme: structureTheme,
    width: width,
    rotationEnabled: rotationEnabled,
    submitLabel: submitLabel,
    onFormChanged: onFormChanged,
    fieldSets:
        fieldSets ??
        const [
          FieldSet(
            name: 'Account',
            children: [
              TestTextField(label: 'username'),
              TestCounterField(label: 'age', initialValue: 18),
            ],
          ),
          FieldSet(
            name: 'Contact',
            children: [TestTextField(label: 'email')],
          ),
        ],
  );
}

Component scoped(
  AsciiThemeProfile profile,
  Component child, {
  TuiThemeData? ambient,
}) {
  Component tree = AsciiThemeScope(profile: profile, child: child);
  if (ambient != null) {
    tree = TuiTheme(data: ambient, child: tree);
  }
  return tree;
}

/// Sentinel ambient theme whose every semantic role has a distinct value,
/// so cell assertions can prove which role painted them.
TuiThemeData sentinelThemeData() => TuiThemeData.dark.copyWith(
  background: const Color(0x010203),
  onBackground: const Color(0x040506),
  surface: const Color(0x070809),
  onSurface: const Color(0x0a0b0c),
  primary: const Color(0x0d0e0f),
  onPrimary: const Color(0x101112),
  secondary: const Color(0x131415),
  onSecondary: const Color(0x161718),
  error: const Color(0x191a1b),
  onError: const Color(0x1e1f20),
  success: const Color(0x212223),
  onSuccess: const Color(0x242526),
  warning: const Color(0x272829),
  onWarning: const Color(0x2a2b2c),
  outline: const Color(0x2d2e2f),
  outlineVariant: const Color(0x303132),
  selectionColor: const Color(0x333435),
);

/// A second distinct ambient palette for color-independence comparisons.
TuiThemeData alternateThemeData() => TuiThemeData.light.copyWith(
  outline: const Color(0xa1a2a3),
  outlineVariant: const Color(0xa4a5a6),
  primary: const Color(0xa7a8a9),
  surface: const Color(0xaaabac),
);

/// Whether the first rendered occurrence of [text] carries the underline
/// decoration a name action uses to mark keyboard focus.
bool isUnderlined(NoctermTester tester, String text) {
  final matches = tester.terminalState.findText(text);
  if (matches.isEmpty) {
    return false;
  }
  final cell = tester.terminalState.getCellAt(matches.first.x, matches.first.y);
  return cell?.style.decoration == TextDecoration.underline;
}

Cell cellAtText(TerminalState state, String text) {
  final matches = state.findText(text);
  expect(
    matches.isNotEmpty,
    isTrue,
    reason: 'expected terminal to contain "$text"',
  );
  final cell = state.getCellAt(matches.first.x, matches.first.y);
  expect(cell, isNotNull, reason: 'expected a cell at the "$text" match');
  return cell!;
}

/// Every rune in the terminal output must be printable ASCII once the
/// controlled user-supplied fixture strings are removed.
void expectStrictAsciiChrome(
  NoctermTester tester, {
  List<String> userText = const [],
}) {
  var output = tester.terminalState.getText();
  for (final fixture in userText) {
    output = output.replaceAll(fixture, '');
  }
  for (final rune in output.runes) {
    if (rune == 0x0a) {
      continue; // line breaks are terminal structure, not chrome glyphs
    }
    expect(
      rune,
      lessThanOrEqualTo(0x7f),
      reason:
          'Noctua-owned chrome emitted a non-ASCII rune '
          '${rune.toRadixString(16)} in "$output"',
    );
  }
}

void main() {
  group('strict ASCII shell chrome', () {
    test('minimal shell replaces Unicode dividers with ASCII rules', () async {
      await testNocterm('ascii minimal rules', (tester) async {
        await tester.pumpComponent(
          scoped(AsciiThemePresets.classicPlus, rotatingFixture((_) => null)),
        );

        final output = tester.terminalState.getText();
        expect(output, isNot(contains('─')));
        expect(output, isNot(contains('═')));
        expect(output, contains('---'));
        expectStrictAsciiChrome(tester);
      });
    });

    test(
      'card shell renders a strict-ASCII frame instead of rounded border',
      () async {
        await testNocterm('ascii card frame', (tester) async {
          await tester.pumpComponent(
            scoped(
              AsciiThemePresets.classicPlus,
              rotatingFixture(
                (_) => null,
                structureTheme: RotatingFormStructureTheme.cardShell,
              ),
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('+'));
          expect(output, isNot(contains('╭')));
          expect(output, isNot(contains('╮')));
          expect(output, isNot(contains('╰')));
          expect(output, isNot(contains('╯')));
          expect(output, isNot(contains('─')));
          expectStrictAsciiChrome(tester);
        });
      },
    );

    test(
      'modal frame renders ASCII frame, centered title, and ASCII dividers',
      () async {
        await testNocterm('ascii modal frame', (tester) async {
          await tester.pumpComponent(
            scoped(
              AsciiThemePresets.classicPlus,
              rotatingFixture(
                (_) => null,
                structureTheme: RotatingFormStructureTheme.modalFrame,
              ),
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, isNot(contains('╔')));
          expect(output, isNot(contains('╗')));
          expect(output, isNot(contains('═')));
          expect(output, isNot(contains('║')));
          // The active field-set name remains the frame title.
          expect(output, contains('Account'));
          expectStrictAsciiChrome(tester);
        });
      },
    );

    test('modal frame uses the heavy shell frame glyph variant', () async {
      await testNocterm('ascii modal heavy frame', (tester) async {
        await tester.pumpComponent(
          scoped(
            AsciiThemePresets.classicPlus,
            rotatingFixture(
              (_) => null,
              structureTheme: RotatingFormStructureTheme.modalFrame,
            ),
          ),
        );

        // Classic Plus heavy shell rules use '=' horizontals, mirroring the
        // compatibility double border's emphasis.
        expect(tester.terminalState.getText(), contains('==='));
      });
    });

    test(
      'inverse bands render strict ASCII without inventing frames',
      () async {
        await testNocterm('ascii inverse bands', (tester) async {
          await tester.pumpComponent(
            scoped(
              AsciiThemePresets.classicPlus,
              rotatingFixture(
                (_) => null,
                structureTheme: RotatingFormStructureTheme.inverseBands,
              ),
            ),
          );

          expectStrictAsciiChrome(tester);
          expect(tester.terminalState.containsText('Account'), isTrue);
          expect(tester.terminalState.containsText('Contact'), isTrue);
        });
      },
    );

    test('twin rail distinguishes the shell frame with equals rules', () async {
      await testNocterm('ascii twin rail shell', (tester) async {
        await tester.pumpComponent(
          scoped(
            AsciiThemePresets.twinRail,
            rotatingFixture(
              (_) => null,
              structureTheme: RotatingFormStructureTheme.cardShell,
            ),
          ),
        );

        // Twin Rail shell frames use '=' horizontal edges.
        expect(tester.terminalState.getText(), contains('+='));
        expectStrictAsciiChrome(tester);
      });
    });

    test('name and submit actions use skin action delimiters', () async {
      await testNocterm('ascii action delimiters', (tester) async {
        await tester.pumpComponent(
          scoped(AsciiThemePresets.caretGate, rotatingFixture((_) => null)),
        );

        expect(tester.terminalState.containsText('< Account >'), isTrue);
        expect(tester.terminalState.containsText('< Contact >'), isTrue);
        expect(tester.terminalState.containsText('< Submit >'), isTrue);
        expect(tester.terminalState.containsText('Previous form'), isFalse);
        expect(tester.terminalState.containsText('Next form'), isFalse);
        expect(tester.terminalState.containsText('[ Submit ]'), isFalse);
      });
    });

    test('bracket engine doubles the action delimiters', () async {
      await testNocterm('ascii bracket actions', (tester) async {
        await tester.pumpComponent(
          scoped(AsciiThemePresets.bracketEngine, rotatingFixture((_) => null)),
        );

        expect(tester.terminalState.containsText('[[ Account ]]'), isTrue);
        expect(tester.terminalState.containsText('[[ Contact ]]'), isTrue);
        expect(tester.terminalState.containsText('[[ Submit ]]'), isTrue);
      });
    });
  });

  group('name strip chrome', () {
    test('every name is bracketed with skin action delimiters', () async {
      await testNocterm('ascii name brackets', (tester) async {
        await tester.pumpComponent(
          scoped(AsciiThemePresets.classicPlus, rotatingFixture((_) => null)),
        );

        expect(tester.terminalState.containsText('[ Account ]'), isTrue);
        expect(tester.terminalState.containsText('[ Contact ]'), isTrue);
      });
    });

    test('name brackets follow the skin delimiter characters', () async {
      await testNocterm('ascii caret names', (tester) async {
        await tester.pumpComponent(
          scoped(AsciiThemePresets.caretGate, rotatingFixture((_) => null)),
        );

        expect(tester.terminalState.containsText('< Account >'), isTrue);
        expect(tester.terminalState.containsText('< Contact >'), isTrue);
        expect(tester.terminalState.containsText('[ Account ]'), isFalse);
        expect(tester.terminalState.containsText('[ Contact ]'), isFalse);
      });
    });

    test('the active visual treatment moves to the newly active name after a committed switch', () async {
      await testNocterm('ascii active treatment moves on switch', (
        tester,
      ) async {
        await tester.pumpComponent(
          scoped(AsciiThemePresets.classicPlus, rotatingFixture((_) => null)),
        );

        final contactBefore = cellAtText(tester.terminalState, 'Contact');
        final contact = tester.terminalState.findText('[ Contact ]').first;
        await tester.tap(contact.x + 2, contact.y);
        await settleSwitch(tester);

        final contactAfter = cellAtText(tester.terminalState, 'Contact');
        expect(
          contactAfter.style.backgroundColor,
          isNot(contactBefore.style.backgroundColor),
        );
        expect(tester.terminalState.containsText('[ Contact ]'), isTrue);
        expect(tester.terminalState.containsText('[ Account ]'), isTrue);
        expect(tester.terminalState.containsText('> email'), isTrue);
      });
    });

    test(
      'keyboard focus keeps its underline affordance in ASCII mode',
      () async {
        await testNocterm('ascii name focus underline', (tester) async {
          await tester.pumpComponent(
            scoped(AsciiThemePresets.classicPlus, rotatingFixture((_) => null)),
          );

          await focusLastNameAction(tester);

          expect(isUnderlined(tester, '[ Contact ]'), isTrue);
        });
      },
    );

    test('a single field set keeps its name as an inert action', () async {
      await testNocterm('ascii single name action', (tester) async {
        await tester.pumpComponent(
          scoped(
            AsciiThemePresets.classicPlus,
            rotatingFixture(
              (_) => null,
              fieldSets: const [
                FieldSet(
                  name: 'Solo',
                  children: [TestTextField(label: 'field')],
                ),
              ],
            ),
          ),
        );

        expect(tester.terminalState.containsText('[ Solo ]'), isTrue);
        await tester.sendKeyEvent(_shiftTab);
        expect(isUnderlined(tester, '[ Solo ]'), isTrue);
        expect(tester.terminalState.containsText('Previous form'), isFalse);
        expectStrictAsciiChrome(tester);
      });
    });
  });

  group('Mission Control', () {
    test(
      'brands the modal frame title as a module heading without counters',
      () async {
        await testNocterm('ascii mission control modal', (tester) async {
          await tester.pumpComponent(
            scoped(
              AsciiThemePresets.missionControl,
              rotatingFixture(
                (_) => null,
                structureTheme: RotatingFormStructureTheme.modalFrame,
              ),
            ),
          );

          final output = tester.terminalState.getText();
          // The user-supplied name is verbatim inside Noctua-owned module
          // chrome; no positional counter is implied.
          expect(output, contains('Account MODULE'));
          expect(output, isNot(contains('1/2')));
          expect(output, isNot(contains('T-')));
          expectStrictAsciiChrome(tester);
        });
      },
    );

    test(
      'does not invent a module heading on structures without a title surface',
      () async {
        for (final structure in [
          RotatingFormStructureTheme.minimal,
          RotatingFormStructureTheme.cardShell,
          RotatingFormStructureTheme.inverseBands,
        ]) {
          await testNocterm('ascii mission control ${structure.name}', (
            tester,
          ) async {
            await tester.pumpComponent(
              scoped(
                AsciiThemePresets.missionControl,
                rotatingFixture((_) => null, structureTheme: structure),
              ),
            );

            expect(tester.terminalState.containsText('MODULE'), isFalse);
            expectStrictAsciiChrome(tester);
          });
        }
      },
    );
  });

  group('Night Owl', () {
    test(
      'brands the modal frame title while preserving the user name',
      () async {
        await testNocterm('ascii night owl modal', (tester) async {
          await tester.pumpComponent(
            scoped(
              AsciiThemePresets.nightOwl,
              rotatingFixture(
                (_) => null,
                structureTheme: RotatingFormStructureTheme.modalFrame,
              ),
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('(o o)'));
          expect(output, contains('Account'));
          expectStrictAsciiChrome(tester);
        });
      },
    );

    test('does not brand structures without a title surface', () async {
      await testNocterm('ascii night owl minimal', (tester) async {
        await tester.pumpComponent(
          scoped(AsciiThemePresets.nightOwl, rotatingFixture((_) => null)),
        );

        expect(tester.terminalState.containsText('(o o)'), isFalse);
        expectStrictAsciiChrome(tester);
      });
    });
  });

  group('fallback treatments', () {
    Future<String> renderedOutput(
      AsciiThemeProfile profile,
      RotatingFormStructureTheme structure,
    ) async {
      String? output;
      await testNocterm('ascii fallback ${structure.name}', (tester) async {
        await tester.pumpComponent(
          scoped(
            profile,
            rotatingFixture((_) => null, structureTheme: structure),
          ),
        );
        output = tester.terminalState.getText();
      });
      return output!;
    }

    test(
      'kanban console falls back without implying retention or completion',
      () async {
        for (final structure in RotatingFormStructureTheme.values) {
          final neutral = await renderedOutput(
            AsciiThemePresets.classicPlus,
            structure,
          );
          final kanban = await renderedOutput(
            AsciiThemePresets.kanbanConsole,
            structure,
          );

          expect(
            kanban,
            neutral,
            reason:
                'kanban ${structure.name} must fall '
                'back to neutral ASCII chrome',
          );
          expect(kanban, isNot(contains('TODO')));
          expect(kanban, isNot(contains('DOING')));
          expect(kanban, isNot(contains('DONE')));
        }
      },
    );

    test(
      'paginated-only treatments fall back rather than wizarding the form',
      () async {
        for (final profile in [
          AsciiThemePresets.stepRail,
          AsciiThemePresets.breadcrumbWizard,
          AsciiThemePresets.milestoneLine,
        ]) {
          final neutral = await renderedOutput(
            AsciiThemePresets.classicPlus,
            RotatingFormStructureTheme.minimal,
          );
          final treated = await renderedOutput(
            profile,
            RotatingFormStructureTheme.minimal,
          );

          expect(
            treated,
            neutral,
            reason:
                '${profile.shellTreatment} must '
                'fall back on a rotating form',
          );
          expect(treated, isNot(contains('1/2')));
        }
      },
    );

    test('review, validation, and pipeline treatments leave the rotating shell neutral', () async {
      for (final profile in [
        AsciiThemePresets.packetTracker,
        AsciiThemePresets.pipelineRunner,
        AsciiThemePresets.reviewSpine,
        AsciiThemePresets.triageConsole,
      ]) {
        final neutral = await renderedOutput(
          AsciiThemePresets.classicPlus,
          RotatingFormStructureTheme.cardShell,
        );
        final treated = await renderedOutput(
          profile,
          RotatingFormStructureTheme.cardShell,
        );

        expect(
          treated,
          neutral,
          reason:
              '${profile.shellTreatment} must '
              'not alter rotating shell chrome',
        );
      }
    });
  });

  group('strict output and user text', () {
    test(
      'controlled output is strict ASCII across all structure themes',
      () async {
        for (final structure in RotatingFormStructureTheme.values) {
          await testNocterm('ascii strict ${structure.name}', (tester) async {
            await tester.pumpComponent(
              scoped(
                AsciiThemePresets.classicPlus,
                rotatingFixture((_) => null, structureTheme: structure),
              ),
            );
            expectStrictAsciiChrome(tester);
          });
        }
      },
    );

    test('user-supplied Unicode names and input text are preserved', () async {
      await testNocterm('ascii unicode user text', (tester) async {
        await tester.pumpComponent(
          scoped(
            AsciiThemePresets.classicPlus,
            rotatingFixture(
              (_) => null,
              structureTheme: RotatingFormStructureTheme.modalFrame,
              fieldSets: const [
                FieldSet(
                  name: 'Café 雪',
                  children: [
                    TestTextField(label: 'naïve', initialValue: 'héllo 雪'),
                  ],
                ),
                FieldSet(
                  name: 'Plain',
                  children: [TestTextField(label: 'other')],
                ),
              ],
            ),
          ),
        );

        expect(tester.terminalState.containsText('Café 雪'), isTrue);
        expect(tester.terminalState.containsText('héllo 雪'), isTrue);
        expectStrictAsciiChrome(
          tester,
          userText: const ['Café 雪', 'héllo 雪', 'naïve'],
        );
      });
    });
  });

  group('interaction regression', () {
    test('switching remains destructive under ASCII chrome', () async {
      await testNocterm('ascii destructive switching', (tester) async {
        await tester.pumpComponent(
          scoped(AsciiThemePresets.classicPlus, rotatingFixture((_) => null)),
        );

        await tester.enterText('ada');
        expect(tester.terminalState.containsText('"ada"'), isTrue);

        // Commit a switch to Contact and back to Account through their
        // individually focused name actions.
        await focusLastNameAction(tester);
        await tester.sendEnter();
        await settleSwitch(tester);
        expect(tester.terminalState.containsText('> email'), isTrue);

        await tester.sendKeyEvent(_shiftTab); // email -> Contact name action
        await tester.sendKeyEvent(_shiftTab); // Contact -> Account action
        await tester.sendEnter();
        await settleSwitch(tester);

        // The returning form is recreated with initial values.
        expect(tester.terminalState.containsText('"ada"'), isFalse);
        expect(tester.terminalState.containsText('> username'), isTrue);
      });
    });

    test(
      'name keyboard focus, inert arrows, and commit survive ASCII chrome',
      () async {
        await testNocterm('ascii name keyboard contract', (tester) async {
          final changes = <RotatingFormChange>[];
          await tester.pumpComponent(
            scoped(
              AsciiThemePresets.classicPlus,
              rotatingFixture((_) => null, onFormChanged: changes.add),
            ),
          );

          // Focus moves directly to Contact. Arrow keys do not create a
          // separate highlight or commit a destructive switch.
          await focusLastNameAction(tester);
          expect(isUnderlined(tester, '[ Contact ]'), isTrue);
          await tester.sendArrowRight();
          expect(changes.length, 0);
          expect(tester.terminalState.containsText('username'), isTrue);
          expect(tester.terminalState.containsText('email'), isFalse);
          expect(tester.terminalState.containsText('[ Account ]'), isTrue);
          expect(tester.terminalState.containsText('[ Contact ]'), isTrue);

          // Enter commits the focused name action.
          await tester.sendEnter();
          await settleSwitch(tester);
          expect(changes, hasLength(1));
          expect(changes.single.activeName, 'Contact');
          expect(tester.terminalState.containsText('> email'), isTrue);
        });
      },
    );

    test(
      'submit ownership, values, and callback payload are unchanged',
      () async {
        await testNocterm('ascii submit ownership', (tester) async {
          RotatingFormSubmission? submission;
          await tester.pumpComponent(
            scoped(
              AsciiThemePresets.classicPlus,
              rotatingFixture((s) {
                submission = s;
                return null;
              }),
            ),
          );

          await tester.enterText('ada');
          // username -> age -> Submit
          await tester.sendTab();
          await tester.sendTab();
          await tester.sendEnter();

          expect(submission, isNotNull);
          expect(submission!.formName, 'Account');
          expect(submission!.formIndex, 0);
          expect(submission!.values['username'], 'ada');
          expect(submission!.values['age'], 18);
        });
      },
    );

    test(
      'rotationEnabled false keeps controls visible but noncommittal',
      () async {
        await testNocterm('ascii rotation disabled', (tester) async {
          final changes = <RotatingFormChange>[];
          await tester.pumpComponent(
            scoped(
              AsciiThemePresets.classicPlus,
              rotatingFixture(
                (_) => null,
                rotationEnabled: false,
                onFormChanged: changes.add,
              ),
            ),
          );

          expect(tester.terminalState.containsText('[ Contact ]'), isTrue);
          expect(tester.terminalState.containsText('Next form'), isFalse);
          final contact = tester.terminalState.findText('[ Contact ]').first;
          await tester.tap(contact.x + 2, contact.y);
          await tester.pump();

          expect(changes.length, 0);
          expect(tester.terminalState.containsText('> username'), isTrue);
        });
      },
    );

    test('per-field-set overrides for label, structure, and width survive', () async {
      await testNocterm('ascii per-set overrides', size: const Size(100, 30), (
        tester,
      ) async {
        await tester.pumpComponent(
          scoped(
            AsciiThemePresets.classicPlus,
            rotatingFixture(
              (_) => null,
              fieldSets: [
                const FieldSet(
                  name: 'Plain',
                  children: [TestTextField(label: 'plainField')],
                ),
                const FieldSet(
                  name: 'Themed',
                  submitLabel: 'Finish',
                  structureTheme: RotatingFormStructureTheme.inverseBands,
                  width: RotatingFormWidth.compact,
                  children: [TestTextField(label: 'themedField')],
                ),
              ],
            ),
          ),
        );

        expect(tester.terminalState.containsText('[ Submit ]'), isTrue);

        int activeNameX(String label) =>
            tester.terminalState.findText('[ $label ]').first.x;
        final fullX = activeNameX('Plain');

        // The Themed name action is one Shift+Tab back from the first field.
        await tester.sendKeyEvent(_shiftTab);
        await tester.sendEnter();
        await settleSwitch(tester);

        expect(tester.terminalState.containsText('[ Finish ]'), isTrue);
        expect(tester.terminalState.containsText('[ Submit ]'), isFalse);
        // The compact width override still resizes the shell on switch.
        expect(activeNameX('Themed'), greaterThan(fullX));

        // inverseBands traversal wraps field -> Submit -> Plain name action.
        await tester.sendTab();
        await tester.sendTab();
        expect(isUnderlined(tester, '[ Plain ]'), isTrue);
        await tester.sendEnter();
        await settleSwitch(tester);
        expect(tester.terminalState.containsText('> plainField'), isTrue);
      });
    });

    test('all structure and width combinations remain operable', () async {
      for (final structure in RotatingFormStructureTheme.values) {
        for (final width in RotatingFormWidth.values) {
          await testNocterm('ascii ${structure.name}/${width.name}', (
            tester,
          ) async {
            await tester.pumpComponent(
              scoped(
                AsciiThemePresets.classicPlus,
                rotatingFixture(
                  (_) => null,
                  structureTheme: structure,
                  width: width,
                ),
              ),
            );
            expect(tester.terminalState.containsText('> username'), isTrue);

            final contact = tester.terminalState.findText('[ Contact ]').first;
            await tester.tap(contact.x + 2, contact.y);
            await settleSwitch(tester);

            final state = tester.terminalState;
            expect(state.containsText('> email'), isTrue);
            expect(state.containsText('> username'), isFalse);
          });
        }
      }
    });
  });

  group('color and structure independence', () {
    test('glyphs are identical under two ambient color themes', () async {
      final outputs = <String>[];
      for (final ambient in [sentinelThemeData(), alternateThemeData()]) {
        await testNocterm('ascii ambient comparison', (tester) async {
          await tester.pumpComponent(
            scoped(
              AsciiThemePresets.classicPlus,
              rotatingFixture(
                (_) => null,
                structureTheme: RotatingFormStructureTheme.cardShell,
              ),
              ambient: ambient,
            ),
          );
          outputs.add(tester.terminalState.getText());
        });
      }

      expect(outputs[0], outputs[1]);
    });

    test('frame colors come from the ambient color theme roles', () async {
      final ambient = sentinelThemeData();
      await testNocterm('ascii shell colors', (tester) async {
        await tester.pumpComponent(
          scoped(
            AsciiThemePresets.classicPlus,
            rotatingFixture(
              (_) => null,
              structureTheme: RotatingFormStructureTheme.cardShell,
            ),
            ambient: ambient,
          ),
        );

        final corner = cellAtText(tester.terminalState, '+');
        expect(corner.style.color, ambient.outline);
        expect(corner.style.backgroundColor, ambient.surface);
      });
    });

    test('modal frame uses the ambient primary role', () async {
      final ambient = sentinelThemeData();
      await testNocterm('ascii modal colors', (tester) async {
        await tester.pumpComponent(
          scoped(
            AsciiThemePresets.classicPlus,
            rotatingFixture(
              (_) => null,
              structureTheme: RotatingFormStructureTheme.modalFrame,
            ),
            ambient: ambient,
          ),
        );

        final corner = cellAtText(tester.terminalState, '+');
        expect(corner.style.color, ambient.primary);
      });
    });
  });

  group('compatibility mode', () {
    test(
      'no scope preserves Unicode frames and bracketed name actions',
      () async {
        await testNocterm('compat rotating chrome', (tester) async {
          await tester.pumpComponent(
            rotatingFixture(
              (_) => null,
              structureTheme: RotatingFormStructureTheme.cardShell,
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('╭'));
          expect(output, contains('─'));
          expect(output, contains('[ Account ]'));
          expect(output, contains('[ Contact ]'));
        });
      },
    );

    test('no scope preserves the modal double frame and title', () async {
      await testNocterm('compat modal chrome', (tester) async {
        await tester.pumpComponent(
          rotatingFixture(
            (_) => null,
            structureTheme: RotatingFormStructureTheme.modalFrame,
          ),
        );

        final output = tester.terminalState.getText();
        expect(output, contains('╔'));
        expect(output, contains('═'));
      });
    });
  });
}
