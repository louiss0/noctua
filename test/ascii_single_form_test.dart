import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

import 'test_fields.dart';

String terminalLine(NoctermTester tester, int y, int width) {
  return tester.terminalState.getTextAt(0, y, length: width)!;
}

void expectStrictAscii(String output) {
  for (final rune in output.runes) {
    expect(
      rune,
      lessThanOrEqualTo(0x7f),
      reason: 'Noctua-owned chrome emitted a non-ASCII rune',
    );
  }
}

void main() {
  group('ASCII structural shells', () {
    test('minimal shell renders skin divider rules without Unicode', () async {
      await testNocterm('ascii single minimal', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.classicPlus,
            child: SingleForm(
              title: 'Profile',
              onSuccess: (_) => null,
              children: const [TestTextField(label: 'name')],
            ),
          ),
        );

        final state = tester.terminalState;
        expect(state.containsText('Profile'), isTrue);
        expect(state.containsText('[ Submit ]'), isTrue);
        expect(state.containsText('─'), isFalse);

        // The minimal arrangement surrounds the body with full-width rules.
        final rule = terminalLine(tester, 1, 80);
        expect(rule, '-' * 80);
      });
    });

    test(
      'card shell renders an ASCII frame instead of rounded Unicode',
      () async {
        await testNocterm('ascii single card shell', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: SingleForm(
                title: 'Profile',
                structureTheme: SingleFormStructureTheme.cardShell,
                onSuccess: (_) => null,
                children: const [TestTextField(label: 'name')],
              ),
            ),
          );

          final state = tester.terminalState;
          expect(state.containsText('+'), isTrue);
          expect(state.containsText('╭'), isFalse);
          expect(state.containsText('╰'), isFalse);
          expect(state.containsText('─'), isFalse);
          expect(state.containsText('│'), isFalse);
          expect(state.containsText('Profile'), isTrue);
          expect(state.containsText('[ Submit ]'), isTrue);
        });
      },
    );

    test(
      'twin rail shell frames use their distinguishing heavy rules',
      () async {
        await testNocterm('ascii single twin rail', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.twinRail,
              child: SingleForm(
                title: 'Profile',
                structureTheme: SingleFormStructureTheme.cardShell,
                onSuccess: (_) => null,
                children: const [TestTextField(label: 'name')],
              ),
            ),
          );

          // The shell frame sits inside one cell of outer padding; its top
          // edge uses the skin's heavy `=` shell rules rather than light `-`.
          final topEdge = terminalLine(tester, 1, 40);
          expect(topEdge.startsWith(' +='), isTrue);
          expect(tester.terminalState.containsText('─'), isFalse);
        });
      },
    );

    test(
      'modal frame renders an ASCII frame with the title in the top edge',
      () async {
        await testNocterm('ascii single modal frame', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: SingleForm(
                title: 'Profile',
                structureTheme: SingleFormStructureTheme.modalFrame,
                onSuccess: (_) => null,
                children: const [TestTextField(label: 'name')],
              ),
            ),
          );

          final state = tester.terminalState;
          expect(state.containsText('╔'), isFalse);
          expect(state.containsText('═'), isFalse);
          expect(state.containsText('║'), isFalse);
          expect(state.findText('Profile'), hasLength(1));

          // The title sits in the frame's top edge.
          final title = state.findText('Profile').first;
          expect(title.y, 1);

          // The submit action remains centered in the modal arrangement.
          final submit = state.findText('[ Submit ]').first;
          expect(submit.x, greaterThan(25));
        });
      },
    );

    test(
      'inverse bands keep their arrangement with strict ASCII chrome',
      () async {
        await testNocterm('ascii single inverse bands', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: SingleForm(
                title: 'Profile',
                structureTheme: SingleFormStructureTheme.inverseBands,
                onSuccess: (_) => null,
                children: const [TestTextField(label: 'name')],
              ),
            ),
          );

          final state = tester.terminalState;
          expect(state.findText('Profile').first.y, 0);
          expect(state.findText('[ Submit ]').first.y, greaterThan(20));
        });
      },
    );

    test(
      'width states remain operable across compact, wide, and full',
      () async {
        for (final width in [
          SingleFormWidth.compact,
          SingleFormWidth.wide,
          SingleFormWidth.full,
        ]) {
          await testNocterm('ascii single width $width', (tester) async {
            Map<String, Object?>? submitted;
            await tester.pumpComponent(
              AsciiThemeScope(
                profile: AsciiThemePresets.classicPlus,
                child: SingleForm(
                  title: 'Profile',
                  width: width,
                  structureTheme: SingleFormStructureTheme.cardShell,
                  onSuccess: (values) {
                    submitted = values;
                    return null;
                  },
                  children: const [TestTextField(label: 'name')],
                ),
              ),
            );

            expect(tester.terminalState.containsText('╭'), isFalse);
            expect(tester.terminalState.containsText('[ Submit ]'), isTrue);

            await tester.enterText('Ada');
            await tester.sendTab();
            await tester.sendEnter();
            expect(submitted, {'name': 'Ada'});
          });
        }
      },
    );

    test('compact width centers a narrower ASCII shell', () async {
      await testNocterm('ascii single compact width', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.classicPlus,
            child: SingleForm(
              title: 'Profile',
              width: SingleFormWidth.compact,
              structureTheme: SingleFormStructureTheme.cardShell,
              onSuccess: (_) => null,
              children: const [TestTextField(label: 'name')],
            ),
          ),
        );

        final corner = tester.terminalState.findText('+').first;
        expect(corner.x, greaterThan(10));
      });
    });

    test('action chrome resolves through the composed skin', () async {
      await testNocterm('ascii single caret actions', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.caretGate,
            child: SingleForm(
              onSuccess: (_) => null,
              children: const [TestTextField(label: 'name')],
            ),
          ),
        );

        expect(tester.terminalState.containsText('< Submit >'), isTrue);
        expect(tester.terminalState.containsText('[ Submit ]'), isFalse);
      });
    });
  });

  group('Night Owl shell treatment', () {
    test('brands the modal frame title surface', () async {
      await testNocterm('ascii night owl modal', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.nightOwl,
            child: SingleForm(
              title: 'Profile',
              structureTheme: SingleFormStructureTheme.modalFrame,
              onSuccess: (_) => null,
              children: const [TestTextField(label: 'name')],
            ),
          ),
        );

        final state = tester.terminalState;
        expect(state.containsText('(o o) NOCTUA'), isTrue);
        // The user-supplied title is preserved rather than rewritten.
        expect(state.containsText('Profile'), isTrue);
      });
    });

    test('brands the modal frame even without a user title', () async {
      await testNocterm('ascii night owl untitled modal', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.nightOwl,
            child: SingleForm(
              structureTheme: SingleFormStructureTheme.modalFrame,
              onSuccess: (_) => null,
              children: const [TestTextField(label: 'name')],
            ),
          ),
        );

        expect(tester.terminalState.containsText('(o o) NOCTUA'), isTrue);
      });
    });

    test(
      'brands the existing title bar in minimal and inverse band shells',
      () async {
        for (final structureTheme in [
          SingleFormStructureTheme.minimal,
          SingleFormStructureTheme.inverseBands,
        ]) {
          await testNocterm('ascii night owl $structureTheme', (tester) async {
            await tester.pumpComponent(
              AsciiThemeScope(
                profile: AsciiThemePresets.nightOwl,
                child: SingleForm(
                  title: 'Profile',
                  structureTheme: structureTheme,
                  onSuccess: (_) => null,
                  children: const [TestTextField(label: 'name')],
                ),
              ),
            );

            final state = tester.terminalState;
            expect(state.containsText('(o o) NOCTUA'), isTrue);
            expect(state.containsText('Profile'), isTrue);
          });
        }
      },
    );

    test('branding stays strict ASCII chrome', () async {
      await testNocterm('ascii night owl strict output', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.nightOwl,
            child: SingleForm(
              title: 'Profile',
              structureTheme: SingleFormStructureTheme.modalFrame,
              onSuccess: (_) => null,
              children: const [TestTextField(label: 'name')],
            ),
          ),
        );

        expectStrictAscii(tester.terminalState.getText());
      });
    });
  });

  group('unsupported shell treatments fall back to neutral chrome', () {
    final unsupported = [
      AsciiShellTreatment.stepRail,
      AsciiShellTreatment.breadcrumbWizard,
      AsciiShellTreatment.milestoneLine,
      AsciiShellTreatment.missionControl,
      AsciiShellTreatment.packetTracker,
      AsciiShellTreatment.pipelineRunner,
      AsciiShellTreatment.kanbanConsole,
      AsciiShellTreatment.reviewSpine,
      AsciiShellTreatment.triageConsole,
    ];

    test('single forms render ordinary shell chrome for every unsupported treatment', () async {
      String? neutralOutput;
      await testNocterm('ascii single neutral baseline', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.classicPlus,
            child: SingleForm(
              title: 'Profile',
              structureTheme: SingleFormStructureTheme.modalFrame,
              onSuccess: (_) => null,
              children: const [TestTextField(label: 'name')],
            ),
          ),
        );
        neutralOutput = tester.terminalState.getText();
      });

      for (final treatment in unsupported) {
        await testNocterm('ascii single fallback ${treatment.name}', (
          tester,
        ) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemeProfile(
                skin: AsciiSkins.classicPlus,
                shellTreatment: treatment,
              ),
              child: SingleForm(
                title: 'Profile',
                structureTheme: SingleFormStructureTheme.modalFrame,
                onSuccess: (_) => null,
                children: const [TestTextField(label: 'name')],
              ),
            ),
          );

          final output = tester.terminalState.getText();
          expect(
            output,
            neutralOutput,
            reason:
                '${treatment.name} must fall back to neutral single-form '
                'shell chrome',
          );
          expect(output.contains('(o o)'), isFalse);
        });
      }
    });
  });

  group('interaction regression', () {
    test(
      'editing, tab traversal, and submission order survive ASCII chrome',
      () async {
        await testNocterm('ascii single interaction proof', (tester) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: SingleForm(
                structureTheme: SingleFormStructureTheme.cardShell,
                onSuccess: (values) {
                  submitted = values;
                  return null;
                },
                children: const [
                  TestTextField(label: 'name'),
                  TestCounterField(label: 'age', initialValue: 18),
                ],
              ),
            ),
          );

          await tester.enterText('Ada');
          await tester.sendTab();
          await tester.sendArrowUp();
          await tester.sendTab();
          await tester.sendEnter();

          expect(submitted, {'name': 'Ada', 'age': 19});
          expect(submitted!.keys.toList(), ['name', 'age']);
        });
      },
    );

    test('shift-tab traversal backwards through the action survives', () async {
      await testNocterm('ascii single reverse traversal', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.classicPlus,
            child: SingleForm(
              onSuccess: (_) => null,
              children: const [TestTextField(label: 'name')],
            ),
          ),
        );

        await tester.sendTab();
        expect(tester.terminalState.containsText('> name'), isFalse);

        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.tab,
            modifiers: ModifierKeys(shift: true),
          ),
        );
        expect(tester.terminalState.containsText('> name'), isTrue);
      });
    });

    test('generated help keeps working with ASCII punctuation', () async {
      await testNocterm('ascii single generated help', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.classicPlus,
            child: SingleForm(
              structureTheme: SingleFormStructureTheme.modalFrame,
              onSuccess: (_) => null,
              children: const [TextInput(label: 'name')],
            ),
          ),
        );

        await tester.sendKey(LogicalKey.f1);
        expect(tester.terminalState.containsText('name - text'), isTrue);
        expect(tester.terminalState.containsText('[ Close ]'), isTrue);

        await tester.sendKey(LogicalKey.escape);
        expect(tester.terminalState.containsText('[ Close ]'), isFalse);
      });
    });
  });

  group('strict ASCII output and user text preservation', () {
    test('controlled ASCII sessions emit no non-ASCII chrome in any structural theme', () async {
      for (final structureTheme in SingleFormStructureTheme.values) {
        await testNocterm('ascii strict scan $structureTheme', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: SingleForm(
                title: 'Profile',
                structureTheme: structureTheme,
                onSuccess: (_) => null,
                children: const [
                  TestTextField(label: 'name', initialValue: 'Ada'),
                ],
              ),
            ),
          );

          expectStrictAscii(tester.terminalState.getText());
        });
      }
    });

    test('user-supplied Unicode titles and input text are preserved', () async {
      await testNocterm('ascii unicode preservation', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.classicPlus,
            child: SingleForm(
              title: 'Profilé 雪',
              structureTheme: SingleFormStructureTheme.modalFrame,
              onSuccess: (_) => null,
              children: const [
                TestTextField(label: 'name', initialValue: 'héllo 雪'),
              ],
            ),
          ),
        );

        expect(tester.terminalState.containsText('Profilé 雪'), isTrue);
        expect(tester.terminalState.containsText('héllo 雪'), isTrue);
      });
    });
  });

  group('color independence', () {
    test('glyph output is identical across ambient color themes', () async {
      final outputs = <String>[];
      for (final ambient in [TuiThemeData.dark, TuiThemeData.light]) {
        await testNocterm('ascii single ambient ${ambient.brightness}', (
          tester,
        ) async {
          await tester.pumpComponent(
            TuiTheme(
              data: ambient,
              child: AsciiThemeScope(
                profile: AsciiThemePresets.classicPlus,
                child: SingleForm(
                  title: 'Profile',
                  structureTheme: SingleFormStructureTheme.cardShell,
                  onSuccess: (_) => null,
                  children: const [TestTextField(label: 'name')],
                ),
              ),
            ),
          );
          outputs.add(tester.terminalState.getText());
        });
      }

      expect(outputs[0], outputs[1]);
    });

    test('shell frame colors come from the ambient color theme', () async {
      await testNocterm('ascii single frame ambient color', (tester) async {
        const accent = Color(0xabcdef);
        final ambient = TuiThemeData.dark.copyWith(outline: accent);
        await tester.pumpComponent(
          TuiTheme(
            data: ambient,
            child: AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: SingleForm(
                title: 'Profile',
                width: SingleFormWidth.full,
                structureTheme: SingleFormStructureTheme.cardShell,
                onSuccess: (_) => null,
                children: const [TestTextField(label: 'name')],
              ),
            ),
          ),
        );

        final corner = tester.terminalState.findText('+').first;
        final cell = tester.terminalState.getCellAt(corner.x, corner.y)!;
        expect(cell.style.color, accent);
      });
    });
  });

  group('no-scope compatibility', () {
    test('without a scope the Unicode shell rendering is unchanged', () async {
      await testNocterm('compat single shells unchanged', (tester) async {
        await tester.pumpComponent(
          SingleForm(
            title: 'Profile',
            structureTheme: SingleFormStructureTheme.cardShell,
            onSuccess: (_) => null,
            children: const [TestTextField(label: 'name')],
          ),
        );

        final state = tester.terminalState;
        expect(state.containsText('╭'), isTrue);
        expect(state.containsText('╰'), isTrue);
      });
    });

    test(
      'without a scope the modal frame keeps double Unicode chrome',
      () async {
        await testNocterm('compat single modal unchanged', (tester) async {
          await tester.pumpComponent(
            SingleForm(
              title: 'Profile',
              structureTheme: SingleFormStructureTheme.modalFrame,
              onSuccess: (_) => null,
              children: const [TestTextField(label: 'name')],
            ),
          );

          final state = tester.terminalState;
          expect(state.containsText('╔'), isTrue);
          expect(state.containsText('(o o) NOCTUA'), isFalse);
        });
      },
    );
  });
}
