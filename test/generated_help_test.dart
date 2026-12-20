import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

const f1Key = KeyboardEvent(logicalKey: LogicalKey.f1);
const escKey = KeyboardEvent(logicalKey: LogicalKey.escape);
const endKey = KeyboardEvent(logicalKey: LogicalKey.end);
const homeKey = KeyboardEvent(logicalKey: LogicalKey.home);
const downKey = KeyboardEvent(logicalKey: LogicalKey.arrowDown);
const upKey = KeyboardEvent(logicalKey: LogicalKey.arrowUp);
const pageDownKey = KeyboardEvent(logicalKey: LogicalKey.pageDown);
const pageUpKey = KeyboardEvent(logicalKey: LogicalKey.pageUp);
const tabKey = KeyboardEvent(logicalKey: LogicalKey.tab);

/// Row index of the first terminal line containing [text], or -1.
int rowOf(TerminalState state, String text) {
  final lines = state.getText().split('\n');
  for (var i = 0; i < lines.length; i++) {
    if (lines[i].contains(text)) return i;
  }
  return -1;
}

void main() {
  test(
    'help opens with the focused field entry near the top of the viewport',
    () async {
      await testNocterm(
        'help anchors focused entry',
        size: const Size(80, 16),
        (tester) async {
          await tester.pumpComponent(
            SingleForm(
              onSuccess: (_) => null,
              children: const [
                TextInput(label: 'first'),
                TextInput(label: 'second'),
                TextInput(label: 'third'),
                TextInput(label: 'fourth'),
                TextInput(label: 'fifth'),
              ],
            ),
          );

          // Focus the fourth field.
          for (var i = 0; i < 3; i++) {
            await tester.sendKeyEvent(tabKey);
          }
          await tester.pump();
          await tester.sendKeyEvent(f1Key);
          await tester.pump();

          final state = tester.terminalState;
          final focusedRow = rowOf(state, '> fourth — text');
          expect(focusedRow, isNonNegative);
          // The header occupies the first rows; the anchored entry begins right
          // after them, and earlier entries are scrolled out of view.
          expect(focusedRow, lessThanOrEqualTo(4));
          expect(state.containsText('first — text'), isFalse);
          expect(state.containsText('fourth — text'), isTrue);
          expect(state.containsText('[ Close ]'), isTrue);
        },
      );
    },
  );

  test(
    'opening help from an action starts at the top of the surface',
    () async {
      await testNocterm(
        'help from action starts at top',
        size: const Size(80, 16),
        (tester) async {
          await tester.pumpComponent(
            SingleForm(
              onSuccess: (_) => null,
              children: const [
                TextInput(label: 'first'),
                TextInput(label: 'second'),
                TextInput(label: 'third'),
                TextInput(label: 'fourth'),
                TextInput(label: 'fifth'),
              ],
            ),
          );

          // Tab to the shell Submit action after the five fields.
          for (var i = 0; i < 5; i++) {
            await tester.sendKeyEvent(tabKey);
          }
          await tester.pump();
          await tester.sendKeyEvent(f1Key);
          await tester.pump();

          final state = tester.terminalState;
          expect(rowOf(state, 'first — text'), isNonNegative);
          expect(rowOf(state, 'first — text'), lessThanOrEqualTo(4));
        },
      );
    },
  );

  test('anchoring clamps naturally near the end of the help content', () async {
    await testNocterm('help anchor clamps at end', size: const Size(80, 14), (
      tester,
    ) async {
      await tester.pumpComponent(
        SingleForm(
          onSuccess: (_) => null,
          children: const [
            TextInput(label: 'first'),
            TextInput(label: 'second'),
            TextInput(label: 'third'),
          ],
        ),
      );

      // Focus the last field.
      await tester.sendKeyEvent(tabKey);
      await tester.sendKeyEvent(tabKey);
      await tester.pump();
      await tester.sendKeyEvent(f1Key);
      await tester.pump();

      final state = tester.terminalState;
      expect(state.containsText('> third — text'), isTrue);
      // The shell reference remains reachable at the end of the surface.
      await tester.sendKeyEvent(endKey);
      await tester.pump();
      expect(tester.terminalState.containsText('Form structure'), isTrue);
      expect(tester.terminalState.containsText('[ Close ]'), isTrue);
    });
  });

  test(
    'help text wraps to the terminal width instead of being truncated',
    () async {
      await testNocterm('help wraps to width', size: const Size(40, 20), (
        tester,
      ) async {
        const explanation =
            'This field stores a short project codename that must stay '
            'unique across the workspace.';
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: const [
              TextInput(label: 'codename', explanation: explanation),
            ],
          ),
        );
        await tester.sendKeyEvent(f1Key);
        await tester.pump();

        // Every word of the explanation is visible, wrapped over lines, and
        // no line ends in an ellipsis.
        final lines = tester.terminalState.getText().split('\n');
        for (final line in lines) {
          expect(line.contains('…'), isFalse);
        }
        final joined = lines.map((line) => line.trim()).join(' ');
        expect(joined, contains('This field stores a short project codename'));
        expect(joined, contains('unique across the workspace.'));
      });
    },
  );

  test(
    'resizing the form region reflows help and re-reveals the focused entry',
    () async {
      await testNocterm('help resize reflow', size: const Size(80, 24), (
        tester,
      ) async {
        await tester.pumpComponent(
          _ResizableHost(
            child: SingleForm(
              onSuccess: (_) => null,
              children: const [
                TextInput(label: 'first'),
                TextInput(label: 'second'),
                TextInput(label: 'third'),
                TextInput(label: 'fourth'),
                TextInput(label: 'fifth'),
              ],
            ),
          ),
        );

        // Focus the third field and open help.
        await tester.sendKeyEvent(tabKey);
        await tester.sendKeyEvent(tabKey);
        await tester.pump();
        await tester.sendKeyEvent(f1Key);
        await tester.pump();
        expect(rowOf(tester.terminalState, '> third — text'), isNonNegative);

        // Scroll away, then shrink the region; the focused entry is revealed
        // again and the Close action stays visible.
        await tester.sendKeyEvent(endKey);
        await tester.pump();
        tester.findState<_ResizableHostState>().resize(14);
        await tester.pump();
        final state = tester.terminalState;
        expect(rowOf(state, '> third — text'), isNonNegative);
        expect(state.containsText('[ Close ]'), isTrue);
      });
    },
  );

  test(
    'help content is a stable snapshot while the surface remains open',
    () async {
      await testNocterm('help snapshot stability', size: const Size(80, 24), (
        tester,
      ) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: const [
              _OverridingCustomField(label: 'cycle'),
              TextInput(label: 'name'),
            ],
          ),
        );

        // Open help while the custom field is idle.
        await tester.sendKeyEvent(f1Key);
        await tester.pump();
        expect(tester.terminalState.containsText('Start the cycle'), isTrue);

        // Close, change the field's state, and reopen: the snapshot is
        // recomputed when help opens.
        await tester.sendKeyEvent(escKey);
        await tester.pump();
        await tester.sendKeyEvent(
          const KeyboardEvent(logicalKey: LogicalKey.enter),
        );
        await tester.pump();
        await tester.sendKeyEvent(f1Key);
        await tester.pump();
        expect(tester.terminalState.containsText('Stop the cycle'), isTrue);
        expect(tester.terminalState.containsText('Start the cycle'), isFalse);
      });
    },
  );

  test('closing help preserves in-progress answers and focus', () async {
    await testNocterm(
      'help preserves answers and focus',
      size: const Size(80, 24),
      (tester) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: const [
              TextInput(label: 'first'),
              TextInput(label: 'second'),
            ],
          ),
        );

        await tester.enterText('Ada');
        await tester.sendKeyEvent(tabKey);
        await tester.enterText('Grace');
        await tester.sendKeyEvent(f1Key);
        await tester.pump();
        await tester.sendKeyEvent(escKey);
        await tester.pump();

        expect(tester.terminalState.containsText('Form help'), isFalse);
        // Focus returned to the second field, so typing appends there.
        await tester.enterText('!');
        final state = tester.findState<TextInputState>();
        expect(state.formController?.snapshot(), {
          'first': 'Ada',
          'second': 'Grace!',
        });
      },
    );
  });

  test('filter picker help opened while the picker is open lists picker keys first', () async {
    await testNocterm(
      'filter picker current-state keys',
      size: const Size(80, 24),
      (tester) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: [
              FilterMultiSelect<String>(
                label: 'topics',
                options: const [ChoiceOption(value: 'forms', label: 'Forms')],
              ),
            ],
          ),
        );

        // Closed state: only the closed-state keys are listed.
        await tester.sendKeyEvent(f1Key);
        await tester.pump();
        final closedText = tester.terminalState.getText();
        expect(closedText, contains('Open the filter picker'));
        expect(closedText, isNot(contains('Move between the query')));

        await tester.sendKeyEvent(escKey);
        await tester.pump();
        await tester.sendEnter();
        await tester.sendKeyEvent(f1Key);
        await tester.pump();
        final openText = tester.terminalState.getText();
        expect(openText, contains('Move between the query and results'));
        expect(openText, contains('Discard changes and close'));
        // Picker-state keys lead; the other-state keys follow.
        expect(
          openText.indexOf('Move between the query and results'),
          lessThan(openText.indexOf('Open the filter picker')),
        );
      },
    );
  });

  test(
    'transfer help lists modal keys with current-state keys first',
    () async {
      await testNocterm(
        'transfer current-state keys',
        size: const Size(80, 24),
        (tester) async {
          await tester.pumpComponent(
            SingleForm(
              onSuccess: (_) => null,
              children: [
                TransferField<String>.modal(
                  label: 'work',
                  lists: const {
                    'available': [
                      TransferOption(value: 'a', label: 'Alpha'),
                      TransferOption(value: 'b', label: 'Beta'),
                    ],
                    'chosen': [],
                  },
                ),
              ],
            ),
          );

          // Closed modal transfer: open + reset keys lead.
          await tester.sendKeyEvent(f1Key);
          await tester.pump();
          final closed = tester.terminalState.getText();
          expect(closed, contains('Open the modal editor'));
          expect(closed, contains('Reset the answer'));
          expect(closed, isNot(contains('Commit the modal draft')));
          expect(closed, isNot(contains('Cancel the modal draft')));

          await tester.sendKeyEvent(escKey);
          await tester.pump();
          await tester.sendEnter();
          await tester.pump();
          await tester.sendKeyEvent(f1Key);
          await tester.pump();
          final open = tester.terminalState.getText();
          expect(open, contains('Done (commits the modal draft)'));
          expect(open, contains('Reset the answer'));
          // The open-state keys come first; the other-state keys follow.
          expect(
            open.indexOf('Done (commits the modal draft)'),
            lessThan(open.indexOf('Reset the answer')),
          );
          await tester.sendKeyEvent(endKey);
          await tester.pump();
          expect(
            tester.terminalState.containsText('Cancel the modal draft'),
            isTrue,
          );
        },
      );
    },
  );

  test(
    'custom fields receive a fallback help entry and can override it',
    () async {
      await testNocterm('custom field help', size: const Size(80, 24), (
        tester,
      ) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: const [
              _PlainCustomField(
                label: 'mood',
                explanation: 'Pick the mood that matches the incident.',
              ),
              _OverridingCustomField(label: 'cycle'),
            ],
          ),
        );
        await tester.sendKeyEvent(f1Key);
        await tester.pump();

        final state = tester.terminalState;
        // Fallback heading and explanation from registered metadata.
        expect(state.containsText('mood — mood picker'), isTrue);
        expect(
          state.containsText('A mood picker form field labeled "mood"'),
          isTrue,
        );
        expect(
          state.containsText('Pick the mood that matches the incident.'),
          isTrue,
        );
        // The overriding field uses its fixed-slot help object.
        expect(state.containsText('cycle — mode switch'), isTrue);
        expect(
          state.containsText('Cycles through modes; current mode is idle.'),
          isTrue,
        );
        expect(state.containsText('Start the cycle'), isTrue);
      });
    },
  );

  test('blank explanations are treated as absent', () async {
    await testNocterm('blank explanation', size: const Size(80, 24), (
      tester,
    ) async {
      await tester.pumpComponent(
        SingleForm(
          onSuccess: (_) => null,
          children: const [TextInput(label: 'name', explanation: '   \n  ')],
        ),
      );
      await tester.sendKeyEvent(f1Key);
      await tester.pump();
      final text = tester.terminalState.getText();
      // Only the built-in explanation is present.
      expect(text, contains('Typing edits the exact text answer'));
      expect(text, contains('the answer is the exact typed string.'));
    });
  });

  test(
    'paginated help groups every mounted field by field set in fixed order',
    () async {
      await testNocterm('paginated help grouping', size: const Size(80, 30), (
        tester,
      ) async {
        await tester.pumpComponent(
          PaginatedForm(
            onSuccess: (_) => null,
            fieldSets: const [
              FieldSet(
                name: 'Identity',
                children: [TextInput(label: 'name')],
              ),
              FieldSet(
                name: 'Contact',
                children: [TextInput(label: 'email')],
              ),
            ],
          ),
        );

        await tester.sendKeyEvent(f1Key);
        await tester.pump();
        expect(tester.terminalState.containsText('name — text'), isTrue);
        // The focused field entry is anchored at the top; scrolling to the
        // start shows its field set heading.
        await tester.sendKeyEvent(homeKey);
        await tester.pump();
        final firstText = tester.terminalState.getText();
        expect(firstText, contains('Field set: Identity'));
        expect(firstText, contains('name — text'));
        // The second field set follows the first and is reached by scrolling.
        await tester.sendKeyEvent(endKey);
        await tester.pump();
        expect(tester.terminalState.containsText('Field set: Contact'), isTrue);
        expect(tester.terminalState.containsText('email — text'), isTrue);
        final endText = tester.terminalState.getText();
        expect(endText, contains('Form structure'));
      });
    },
  );

  test(
    'generated help output stays strictly ASCII under an ASCII profile',
    () async {
      await testNocterm('ascii generated help', size: const Size(80, 24), (
        tester,
      ) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.classicPlus,
            child: SingleForm(
              onSuccess: (_) => null,
              children: const [
                TextInput(label: 'name', explanation: 'Use a short codename.'),
              ],
            ),
          ),
        );
        await tester.sendKeyEvent(f1Key);
        await tester.pump();
        final text = tester.terminalState.getText();
        expect(text, contains('name - text'));
        expect(text, contains('[ Close ]'));
        for (final rune in text.runes) {
          expect(rune, lessThan(128), reason: 'non-ASCII glyph in help');
        }
      });
    },
  );
}

class _ResizableHost extends StatefulComponent {
  const _ResizableHost({required this.child});

  final Component child;

  @override
  State<_ResizableHost> createState() => _ResizableHostState();
}

class _ResizableHostState extends State<_ResizableHost> {
  var _height = 24.0;

  void resize(double height) {
    setState(() => _height = height);
  }

  @override
  Component build(BuildContext context) {
    // Align loosens the tight root constraints so the host height can change.
    return Align(
      alignment: Alignment.topLeft,
      child: SizedBox(height: _height, child: component.child),
    );
  }
}

/// Custom field that does not override `fieldHelp`: it receives the safe
/// fallback generated from its label and control kind.
class _PlainCustomField extends StatefulFormField {
  const _PlainCustomField({required super.label, super.explanation});

  @override
  State<_PlainCustomField> createState() => _PlainCustomFieldState();
}

class _PlainCustomFieldState extends FormFieldState<_PlainCustomField> {
  @override
  Object? readValue() => null;

  @override
  String get controlKind => 'mood picker';

  @override
  Component build(BuildContext context) =>
      Text(component.label, style: const TextStyle(color: Color(0xFF000000)));
}

/// Custom field that overrides the canonical fixed-slot help object.
class _OverridingCustomField extends StatefulFormField {
  const _OverridingCustomField({required super.label});

  @override
  State<_OverridingCustomField> createState() => _OverridingCustomFieldState();
}

class _OverridingCustomFieldState
    extends FormFieldState<_OverridingCustomField> {
  var _mode = 'idle';

  @override
  Object? readValue() => _mode;

  @override
  String get controlKind => 'mode switch';

  @override
  FormFieldHelp get fieldHelp => composeFieldHelp(
    explanation: 'Cycles through modes; current mode is $_mode.',
    applicationExplanation: component.explanation,
    keys: [
      if (_mode == 'idle')
        const FormKeyHelp(key: 'Enter', description: 'Start the cycle'),
      if (_mode != 'idle')
        const FormKeyHelp(key: 'Escape', description: 'Stop the cycle'),
      const FormKeyHelp(key: 'Tab', description: 'Leave the field'),
    ],
  );

  @override
  Component build(BuildContext context) {
    return Focusable(
      focused: isFocused,
      onKeyEvent: (event) {
        if (event.logicalKey == LogicalKey.enter) {
          setState(() => _mode = 'running');
          return true;
        }
        if (event.logicalKey == LogicalKey.escape) {
          setState(() => _mode = 'idle');
          return true;
        }
        return false;
      },
      child: Text(_mode),
    );
  }
}
