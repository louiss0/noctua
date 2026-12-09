import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

String terminalLine(NoctermTester tester, int y, int width) {
  return tester.terminalState.getTextAt(0, y, length: width)!;
}

void expectPrintableAsciiOutput(String output) {
  for (final rune in output.replaceAll('\n', '').runes) {
    expect(
      rune,
      greaterThanOrEqualTo(0x20),
      reason: 'terminal output contains a control character',
    );
    expect(
      rune,
      lessThanOrEqualTo(0x7e),
      reason: 'terminal output contains non-ASCII chrome',
    );
  }
}

KeyboardEvent ctrlKey(LogicalKey key) {
  return KeyboardEvent(logicalKey: key, modifiers: ModifierKeys(ctrl: true));
}

void main() {
  group('foundational ASCII skins', () {
    test('all text-family inputs render printable ASCII chrome', () async {
      await testNocterm(
        'ascii text family strict chrome',
        size: const Size(90, 42),
        (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextInput(label: 'text', initialValue: 'abc', width: 20),
                  MultilineTextInput(
                    label: 'multiline',
                    initialValue: 'one\ntwo',
                    width: 20,
                    maxLines: 2,
                    standaloneFocused: false,
                  ),
                  SearchInput(
                    label: 'search',
                    initialValue: 'ada',
                    width: 20,
                    standaloneFocused: false,
                  ),
                  EmailInput(
                    label: 'email',
                    initialValue: 'ada@example.com',
                    width: 24,
                    standaloneFocused: false,
                  ),
                  UrlInput(
                    label: 'url',
                    initialValue: 'https://example.com',
                    width: 26,
                    standaloneFocused: false,
                  ),
                  TelephoneInput(
                    label: 'phone',
                    initialValue: '+1 555-0100',
                    width: 20,
                    standaloneFocused: false,
                  ),
                  PasswordInput(
                    label: 'password',
                    initialValue: 'secret',
                    width: 20,
                    standaloneFocused: false,
                  ),
                  SuggestedTextInput(
                    label: 'suggested',
                    initialValue: 'ad',
                    width: 20,
                    standaloneFocused: false,
                    suggestions: [TextSuggestion(label: 'Ada Lovelace')],
                  ),
                ],
              ),
            ),
          );

          final output = tester.terminalState.getText();
          for (final label in [
            'text',
            'multiline',
            'search',
            'email',
            'url',
            'phone',
            'password',
            'suggested',
          ]) {
            expect(output, contains(label));
          }
          expect(terminalLine(tester, 1, 20), '+${'=' * 18}+');
          expect(output, contains('******'));
          expect(output, isNot(contains('╭')));
          expect(output, isNot(contains('┏')));
          expectPrintableAsciiOutput(output);
        },
      );
    });

    test('representative skins use distinguishing control glyphs', () async {
      await testNocterm('ascii soft slash text input', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.softSlash,
            child: const TextInput(
              label: 'name',
              initialValue: 'Ada',
              width: 16,
            ),
          ),
        );

        final top = terminalLine(tester, 1, 16);
        expect(top[0], '/');
        expect(top.substring(1, 15), '=' * 14);
        expect(top[15], r'\');
      });

      await testNocterm('ascii pipe ledger text input', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.pipeLedger,
            child: const TextInput(
              label: 'name',
              initialValue: 'Ada',
              width: 16,
            ),
          ),
        );

        final row = terminalLine(tester, 1, 16);
        expect(row[0], '|');
        expect(row[15], '|');
        expect(row.substring(2, 5), 'Ada');
      });

      await testNocterm('ascii underscore typeform text input', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.underscoreTypeform,
            child: const TextInput(
              label: 'name',
              initialValue: 'Ada',
              width: 16,
            ),
          ),
        );

        expect(terminalLine(tester, 2, 16), '_' * 16);
      });
    });
  });

  group('Vault Door', () {
    test('uses heavy shell-frame chrome for passwords while ordinary text stays neutral', () async {
      await testNocterm('ascii vault door password frame', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemeProfile(
              skin: AsciiSkins.hashWall,
              componentTreatments: const [AsciiComponentTreatment.vaultDoor],
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PasswordInput(
                  label: 'passphrase',
                  initialValue: 'secret',
                  obscuringCharacter: '*',
                  width: 24,
                ),
                TextInput(
                  label: 'ordinary',
                  initialValue: 'Ada',
                  width: 24,
                  standaloneFocused: false,
                ),
              ],
            ),
          ),
        );

        final output = tester.terminalState.getText();
        expect(output, contains('# ******'));
        expect(output, isNot(contains('| ******')));
        expect(output, contains('| Ada'));
        expect(output, isNot(contains('# Ada')));
      });
    });

    test(
      'routes the default mask through the skin without changing the answer',
      () async {
        await testNocterm('ascii vault door mask and answer', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemeProfile(
                skin: AsciiSkins.hashWall,
                componentTreatments: const [AsciiComponentTreatment.vaultDoor],
              ),
              child: const PasswordInput(
                label: 'passphrase',
                initialValue: 'secret',
                width: 24,
              ),
            ),
          );

          expect(tester.terminalState.containsText('# ######'), isTrue);
          expect(tester.terminalState.containsText('secret'), isFalse);
          expect(tester.findState<TextInputState>().readValue(), 'secret');
        });
      },
    );
  });

  group('Suggestion Dock', () {
    test('attaches a titled ASCII drawer to matching suggestions', () async {
      await testNocterm('ascii suggestion dock drawer', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.suggestionDock,
            child: const SuggestedTextInput(
              label: 'assignee',
              initialValue: 'ada',
              width: 30,
              suggestions: [
                TextSuggestion(label: 'Ada Lovelace'),
                TextSuggestion(label: 'Adam Smith'),
              ],
            ),
          ),
        );

        final output = tester.terminalState.getText();
        expect(output, contains('suggestions'));
        expect(output, contains('|   Ada Lovelace'));
        expect(output, contains('|   Adam Smith'));

        await tester.sendArrowDown();
        expect(tester.terminalState.containsText('| > Ada Lovelace'), isTrue);
      });
    });

    test(
      'uses ASCII continuation punctuation when the drawer title is truncated',
      () async {
        await testNocterm('ascii suggestion dock continuation', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.suggestionDock,
              child: const SuggestedTextInput(
                label: 'assignee',
                initialValue: 'ada',
                width: 10,
                suggestions: [TextSuggestion(label: 'Ada Lovelace')],
              ),
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('s...'));
          expect(output, isNot(contains('…')));
        });
      },
    );

    test('suggestion keys keep working with the dock attached', () async {
      await testNocterm('ascii suggestion dock keys', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.suggestionDock,
            child: const SuggestedTextInput(
              label: 'city',
              width: 28,
              suggestions: [
                TextSuggestion(label: 'London', value: 'LON'),
                TextSuggestion(label: 'Lisbon', value: 'LIS'),
              ],
            ),
          ),
        );

        await tester.sendArrowDown();
        expect(tester.terminalState.containsText('| > London'), isTrue);
        await tester.sendArrowDown();
        expect(tester.terminalState.containsText('| > Lisbon'), isTrue);
        await tester.sendEnter();

        final state = tester.findState<TextInputState>();
        expect(state.text, 'LIS');
        expect(tester.terminalState.containsText('| > Lisbon'), isFalse);
      });
    });

    test(
      'suggested input falls back to a neutral list without the treatment',
      () async {
        await testNocterm('ascii suggestion neutral fallback', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.vaultDoor,
              child: const SuggestedTextInput(
                label: 'assignee',
                initialValue: 'ada',
                width: 30,
                suggestions: [TextSuggestion(label: 'Ada Lovelace')],
              ),
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('  Ada Lovelace'));
          expect(output, isNot(contains('suggestions')));
        });
      },
    );

    test(
      'search input remains neutral instead of growing a fake dock',
      () async {
        await testNocterm('ascii search neutral fallback', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.suggestionDock,
              child: const SearchInput(
                label: 'search',
                initialValue: 'ada',
                width: 30,
              ),
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, isNot(contains('suggestions')));
          expect(output, contains('+${'=' * 28}+'));
        });
      },
    );
  });

  group('interaction regression', () {
    test('editing, cursor movement, selection, focus, clear keys, and exact submission survive', () async {
      await testNocterm('ascii text interaction regression', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.classicPlus,
            child: SingleForm(
              onSubmit: (values) => submitted = values,
              children: const [
                TextInput(label: 'name', width: 16),
                SearchInput(label: 'query', initialValue: 'forms', width: 16),
              ],
            ),
          ),
        );

        await tester.enterText('abc');
        final nameState = tester.findState<TextInputState<TextInput>>();
        expect(nameState.controller.selection.extentOffset, 3);

        await tester.sendArrowLeft();
        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.arrowLeft,
            modifiers: ModifierKeys(shift: true),
          ),
        );
        expect(nameState.controller.selection.start, 1);
        expect(nameState.controller.selection.end, 2);

        await tester.enterText('Z');
        await tester.sendBackspace();
        expect(nameState.text, 'ac');

        await tester.sendTab();
        expect(tester.terminalState.containsText('> query'), isTrue);
        await tester.sendKeyEvent(ctrlKey(LogicalKey.keyU));
        expect(tester.findState<TextInputState<SearchInput>>().text, '');

        await tester.sendTab();
        await tester.sendEnter();
        expect(submitted, {'name': 'ac', 'query': ''});
      });
    });

    test('single-line paste keeps newline normalization behavior', () async {
      await testNocterm('ascii single-line paste newline', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.classicPlus,
            child: const TextInput(
              label: 'single',
              initialValue: 'a',
              width: 20,
            ),
          ),
        );

        ClipboardManager.copy('b\nc');
        await tester.sendKeyEvent(ctrlKey(LogicalKey.keyV));

        expect(tester.findState<TextInputState>().text, 'ab c');
      });
    });

    test('multiline Enter and paste preserve newline behavior', () async {
      await testNocterm('ascii multiline newline paste', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.classicPlus,
            child: const MultilineTextInput(
              label: 'notes',
              initialValue: 'first',
              width: 24,
              maxLines: 4,
            ),
          ),
        );

        await tester.sendEnter();
        ClipboardManager.copy(' pasted\r\nline');
        await tester.sendKeyEvent(ctrlKey(LogicalKey.keyV));

        expect(tester.findState<TextInputState>().text, 'first\n pasted\nline');
      });
    });

    test(
      'unlimited multiline keeps its intrinsic geometry inside the ASCII frame',
      () async {
        await testNocterm('ascii multiline unlimited geometry', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: const MultilineTextInput(
                label: 'notes',
                initialValue: 'one\ntwo\nthree',
                width: 24,
                maxLines: null,
              ),
            ),
          );

          // Unlimited multiline geometry must not be clamped to a single row:
          // every line of the existing answer stays visible inside the frame.
          final output = tester.terminalState.getText();
          expect(output, contains('one'));
          expect(output, contains('two'));
          expect(output, contains('three'));
        });
      },
    );

    test(
      'unlimited multiline compatibility mode also keeps every line visible',
      () async {
        await testNocterm('compatibility multiline unlimited geometry', (
          tester,
        ) async {
          await tester.pumpComponent(
            const MultilineTextInput(
              label: 'notes',
              initialValue: 'one\ntwo\nthree',
              width: 24,
              maxLines: null,
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('one'));
          expect(output, contains('two'));
          expect(output, contains('three'));
        });
      },
    );

    test(
      'mouse positioning still targets the editor inside the ASCII frame',
      () async {
        await testNocterm('ascii text mouse positioning', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: const TextInput(
                label: 'name',
                initialValue: 'abcd',
                width: 16,
              ),
            ),
          );

          await tester.tap(4, 2);
          final state = tester.findState<TextInputState>();
          expect(state.controller.selection.extentOffset, 2);

          await tester.enterText('X');
          expect(state.text, 'abXcd');
        });
      },
    );
  });

  group('text ownership and compatibility', () {
    test(
      'user-supplied Unicode text, placeholders, and suggestions survive',
      () async {
        await testNocterm(
          'ascii text unicode user data',
          size: const Size(90, 30),
          (tester) async {
            await tester.pumpComponent(
              AsciiThemeScope(
                profile: AsciiThemePresets.classicPlus,
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SuggestedTextInput(
                      label: 'suggested',
                      initialValue: 'zo',
                      width: 34,
                      suggestions: [TextSuggestion(label: 'Zoë 北京')],
                    ),
                    TextInput(
                      label: 'text',
                      initialValue: 'héllo 雪',
                      width: 34,
                      standaloneFocused: false,
                    ),
                    EmailInput(
                      label: 'email',
                      placeholder: 'usuário@example…',
                      width: 34,
                      standaloneFocused: false,
                    ),
                  ],
                ),
              ),
            );

            final output = tester.terminalState.getText();
            expect(output, contains('Zoë 北京'));
            expect(output, contains('héllo 雪'));
            expect(output, contains('usuário@example…'));
          },
        );
      },
    );

    test(
      'no scope preserves Unicode compatibility rendering exactly',
      () async {
        await testNocterm('ascii text compatibility output', (tester) async {
          await tester.pumpComponent(
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PasswordInput(
                  label: 'password',
                  initialValue: 'secret',
                  width: 20,
                  standaloneFocused: false,
                ),
                SuggestedTextInput(
                  label: 'city',
                  width: 20,
                  suggestions: [TextSuggestion(label: 'London')],
                ),
              ],
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('╭'));
          expect(output, contains('╮'));
          expect(output, contains('╰'));
          expect(output, contains('╯'));
          expect(output, contains('••••••'));
          expect(output, contains('  London'));
          expect(output, isNot(contains('suggestions')));
        });
      },
    );
  });
}
