import 'package:nocterm/nocterm.dart';
import 'package:test/test.dart';
import 'package:noctua/noctua.dart';

import 'test_fields.dart';

const f1Key = KeyboardEvent(logicalKey: LogicalKey.f1);

KeyboardEvent ctrl(LogicalKey key) =>
    KeyboardEvent(logicalKey: key, modifiers: const ModifierKeys(ctrl: true));

void main() {
  test(
    'generated help opens, describes fields, closes, and preserves answers',
    () async {
      await testNocterm('single form help', (tester) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: const [TestTextField(label: 'name')],
          ),
        );

        await tester.enterText('Ada');
        await tester.sendKeyEvent(f1Key);
        await tester.pump();

        expect(tester.terminalState.containsText('Form help'), isTrue);
        expect(tester.terminalState.containsText('name'), isTrue);
        expect(tester.terminalState.containsText('Tab'), isTrue);

        await tester.sendKeyEvent(
          const KeyboardEvent(logicalKey: LogicalKey.escape),
        );
        await tester.pump();
        expect(tester.terminalState.containsText('Form help'), isFalse);
        expect(tester.terminalState.containsText('"Ada"'), isTrue);
      });
    },
  );

  test('paginated help groups fields by field set name', () async {
    await testNocterm('paginated form help', (tester) async {
      await tester.pumpComponent(
        PaginatedForm(
          onSuccess: (_) => null,
          fieldSets: const [
            FieldSet(
              name: 'Identity',
              children: [TestTextField(label: 'name')],
            ),
            FieldSet(
              name: 'Contact',
              children: [TestTextField(label: 'email')],
            ),
          ],
        ),
      );

      await tester.sendKeyEvent(f1Key);
      await tester.pump();

      // The focused field's entry is anchored near the top; its field set
      // heading sits just above it at the start of the surface.
      expect(tester.terminalState.containsText('name'), isTrue);
      await tester.sendKeyEvent(
        const KeyboardEvent(logicalKey: LogicalKey.home),
      );
      await tester.pump();
      expect(tester.terminalState.containsText('Identity'), isTrue);
      expect(tester.terminalState.containsText('name'), isTrue);

      // Later field sets follow in configured order.
      for (var i = 0; i < 200; i++) {
        if (tester.terminalState.containsText('Contact')) break;
        await tester.sendKeyEvent(
          const KeyboardEvent(logicalKey: LogicalKey.arrowDown),
        );
        await tester.pump();
      }
      expect(tester.terminalState.containsText('Contact'), isTrue);
      expect(tester.terminalState.containsText('email'), isTrue);
    });
  });

  test('rotating help shows the active field set only and warns that switching is destructive', () async {
    await testNocterm('rotating form help', (tester) async {
      await tester.pumpComponent(
        RotatingForm(
          onSuccess: (_) => null,
          fieldSets: const [
            FieldSet(
              name: 'Signup',
              children: [TestTextField(label: 'email')],
            ),
            FieldSet(
              name: 'Profile',
              children: [TestTextField(label: 'display')],
            ),
          ],
        ),
      );

      await tester.sendKeyEvent(f1Key);
      await tester.pump();

      // Inactive rotating field sets are not mounted or described.
      expect(tester.terminalState.containsText('Profile'), isFalse);
      expect(tester.terminalState.containsText('display'), isFalse);
      expect(tester.terminalState.containsText('email'), isTrue);
      await tester.sendKeyEvent(
        const KeyboardEvent(logicalKey: LogicalKey.home),
      );
      await tester.pump();
      expect(tester.terminalState.containsText('Signup'), isTrue);

      for (final expected in [
        'discards',
        'Name actions switch directly',
        'Submit emits only the active field set',
      ]) {
        var found = false;
        for (var i = 0; i < 200 && !found; i++) {
          found = tester.terminalState.containsText(expected);
          if (found) break;
          await tester.sendKeyEvent(
            const KeyboardEvent(logicalKey: LogicalKey.arrowDown),
          );
          await tester.pump();
        }
        expect(found, isTrue, reason: expected);
      }
    });
  });

  test('navigation mode moves field sets without wrapping and preserves editing mode', () async {
    await testNocterm('paginated navigation mode', (tester) async {
      await tester.pumpComponent(
        PaginatedForm(
          onSuccess: (_) => null,
          fieldSets: const [
            FieldSet(
              name: 'One',
              children: [TestTextField(label: 'first')],
            ),
            FieldSet(
              name: 'Two',
              children: [TestTextField(label: 'second')],
            ),
          ],
        ),
      );

      await tester.enterText('h');
      expect(tester.terminalState.containsText('"h"'), isTrue);

      await tester.sendKeyEvent(ctrl(LogicalKey.keyX));
      await tester.pump();
      expect(tester.terminalState.containsText('NAV MODE'), isTrue);
      expect(tester.terminalState.containsText('F1/? help'), isTrue);

      await tester.sendKeyEvent(
        const KeyboardEvent(logicalKey: LogicalKey.arrowLeft),
      );
      await tester.pump();
      expect(tester.terminalState.containsText('Step 1/2: One'), isTrue);

      await tester.sendKeyEvent(
        const KeyboardEvent(logicalKey: LogicalKey.arrowRight),
      );
      await tester.pump();
      expect(tester.terminalState.containsText('Step 2/2: Two'), isTrue);

      await tester.sendKeyEvent(
        const KeyboardEvent(logicalKey: LogicalKey.arrowRight),
      );
      await tester.pump();
      expect(tester.terminalState.containsText('Step 2/2: Two'), isTrue);

      await tester.sendKeyEvent(
        const KeyboardEvent(logicalKey: LogicalKey.escape),
      );
      await tester.pump();
      expect(tester.terminalState.containsText('NAV MODE'), isFalse);
      expect(tester.terminalState.containsText('Step 2/2: Two'), isTrue);
    });
  });

  test(
    'tab traversal continues to move focus while navigation mode is active',
    () async {
      await testNocterm('navigation mode tab traversal', (tester) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: const [
              TestTextField(label: 'first'),
              TestTextField(label: 'second'),
            ],
          ),
        );

        await tester.enterText('a');
        await tester.sendKeyEvent(ctrl(LogicalKey.keyX));
        await tester.sendTab();
        await tester.sendKeyEvent(
          const KeyboardEvent(logicalKey: LogicalKey.escape),
        );
        await tester.enterText('x');

        expect(tester.terminalState.containsText('"ax"'), isFalse);
        expect(tester.terminalState.containsText('"x"'), isTrue);
      });
    },
  );

  test('navigation mode rotates field sets with wrapping', () async {
    await testNocterm('rotating navigation mode', (tester) async {
      await tester.pumpComponent(
        RotatingForm(
          onSuccess: (_) => null,
          fieldSets: const [
            FieldSet(
              name: 'One',
              children: [TestTextField(label: 'first')],
            ),
            FieldSet(
              name: 'Two',
              children: [TestTextField(label: 'second')],
            ),
          ],
        ),
      );

      await tester.sendKeyEvent(ctrl(LogicalKey.keyX));
      await tester.sendKeyEvent(
        const KeyboardEvent(logicalKey: LogicalKey.arrowRight),
      );
      await tester.pump();
      expect(tester.terminalState.containsText(' Two '), isTrue);

      await tester.sendKeyEvent(
        const KeyboardEvent(logicalKey: LogicalKey.arrowRight),
      );
      await tester.pump();
      expect(tester.terminalState.containsText(' One '), isTrue);
    });
  });

  test('vim keys navigate only in navigation mode', () async {
    await testNocterm('vim navigation mode', (tester) async {
      await tester.pumpComponent(
        PaginatedForm(
          vimNavigation: true,
          onSuccess: (_) => null,
          fieldSets: const [
            FieldSet(
              name: 'One',
              children: [TestTextField(label: 'first')],
            ),
            FieldSet(
              name: 'Two',
              children: [TestTextField(label: 'second')],
            ),
          ],
        ),
      );

      await tester.enterText('hjk');
      expect(tester.terminalState.containsText('"hjk"'), isTrue);

      await tester.sendKeyEvent(ctrl(LogicalKey.keyX));
      await tester.sendKeyEvent(
        const KeyboardEvent(logicalKey: LogicalKey.keyL, character: 'l'),
      );
      await tester.pump();
      expect(tester.terminalState.containsText('Step 2/2: Two'), isTrue);

      await tester.sendKeyEvent(
        const KeyboardEvent(logicalKey: LogicalKey.keyI, character: 'i'),
      );
      await tester.pump();
      expect(tester.terminalState.containsText('NAV MODE'), isFalse);
    });
  });

  test('unhandled escape enters navigation mode only when vim navigation is enabled', () async {
    await testNocterm('vim escape navigation activation', (tester) async {
      await tester.pumpComponent(
        SingleForm(
          vimNavigation: true,
          onSuccess: (_) => null,
          children: const [TestTextField(label: 'name')],
        ),
      );

      await tester.sendKeyEvent(
        const KeyboardEvent(logicalKey: LogicalKey.escape),
      );
      await tester.pump();
      expect(tester.terminalState.containsText('NAV MODE'), isTrue);
    });

    await testNocterm('plain escape does not enter navigation', (tester) async {
      await tester.pumpComponent(
        SingleForm(
          onSuccess: (_) => null,
          children: const [TestTextField(label: 'name')],
        ),
      );

      await tester.sendKeyEvent(
        const KeyboardEvent(logicalKey: LogicalKey.escape),
      );
      await tester.pump();
      expect(tester.terminalState.containsText('NAV MODE'), isFalse);
    });
  });

  test(
    'a focused control consumes escape before vim navigation mode activation',
    () async {
      await testNocterm('vim escape control precedence', (tester) async {
        await tester.pumpComponent(
          SingleForm(
            vimNavigation: true,
            onSuccess: (_) => null,
            children: const [
              TextInput(
                label: 'city',
                suggestions: [TextSuggestion(label: 'London')],
              ),
            ],
          ),
        );

        expect(tester.terminalState.containsText('London'), isTrue);
        await tester.sendEscape();
        await tester.pump();
        expect(tester.terminalState.containsText('London'), isFalse);
        expect(tester.terminalState.containsText('NAV MODE'), isFalse);

        await tester.sendEscape();
        await tester.pump();
        expect(tester.terminalState.containsText('NAV MODE'), isTrue);
      });
    },
  );

  test(
    'single-form structural arrows are harmless no-ops in navigation mode',
    () async {
      await testNocterm('single navigation mode', (tester) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: const [TestTextField(label: 'name')],
          ),
        );

        await tester.enterText('Ada');
        await tester.sendKeyEvent(ctrl(LogicalKey.keyX));
        await tester.sendKeyEvent(
          const KeyboardEvent(logicalKey: LogicalKey.arrowRight),
        );
        await tester.sendKeyEvent(
          const KeyboardEvent(logicalKey: LogicalKey.escape),
        );
        await tester.pump();

        expect(tester.terminalState.containsText('"Ada"'), isTrue);
        expect(tester.terminalState.containsText('NAV MODE'), isFalse);
      });
    },
  );

  test('catalog families expose control kinds and concise key help', () async {
    await testNocterm('catalog metadata', (tester) async {
      final controller = FormController();
      await tester.pumpComponent(
        SingleForm(
          controller: controller,
          onSuccess: (_) => null,
          children: [
            const TextInput(label: 'text'),
            CheckboxField(label: 'boolean'),
            Select<String>(
              label: 'choice',
              options: [ChoiceOption(value: 'a', label: 'A')],
            ),
            IntegerField(label: 'number'),
            DateField(label: 'date'),
            SingleFilePickerField(
              label: 'file',
              startDirectory: '.',
              maxEntries: 2,
            ),
            ColorPaletteField(
              label: 'color',
              swatches: [ColorSwatch('red', RgbColor(255, 0, 0))],
            ),
          ],
        ),
      );

      final views = {
        for (final view in controller.fieldViews) view.label: view,
      };
      for (final label in [
        'text',
        'boolean',
        'choice',
        'number',
        'date',
        'file',
        'color',
      ]) {
        final view = views[label];
        expect(view, isNotNull, reason: label);
        expect(view!.controlKind.isNotEmpty, isTrue, reason: label);
        expect(view.fieldHelp.keys.isNotEmpty, isTrue, reason: label);
        expect(view.fieldHelp.explanation.isNotEmpty, isTrue, reason: label);
      }
      expect(views['choice']!.controlKind, contains('select'));
      expect(
        views['date']!.fieldHelp.keys.map((help) => help.key).join(' '),
        contains('Left/Right'),
      );
      expect(
        views['file']!.fieldHelp.keys.map((help) => help.description).join(' '),
        contains('parent directory'),
      );

      await tester.sendKeyEvent(f1Key);
      await tester.pump();
      expect(tester.terminalState.containsText('text — text'), isTrue);
      // Entries appear in field order and later ones are reached by scrolling.
      for (final heading in [
        'boolean — checkbox',
        'choice — single select',
        'number — integer control',
        'date — date',
        'file — file picker',
        'color — color palette',
      ]) {
        await tester.sendKeyEvent(
          const KeyboardEvent(logicalKey: LogicalKey.end),
        );
        await tester.pump();
        await tester.sendKeyEvent(
          const KeyboardEvent(logicalKey: LogicalKey.home),
        );
        await tester.pump();
        var found = tester.terminalState.containsText(heading);
        if (!found) {
          // Scroll down until the entry comes into view.
          for (var i = 0; i < 200 && !found; i++) {
            await tester.sendKeyEvent(
              const KeyboardEvent(logicalKey: LogicalKey.arrowDown),
            );
            await tester.pump();
            found = tester.terminalState.containsText(heading);
          }
        }
        expect(found, isTrue, reason: heading);
      }
    }, size: const Size(100, 30));
  });

  test('the fixed help key is F1 rather than a configurable chord', () async {
    await testNocterm('fixed F1 help', (tester) async {
      await tester.pumpComponent(
        SingleForm(
          onSuccess: (_) => null,
          children: const [TestTextField(label: 'name')],
        ),
      );

      await tester.sendKeyEvent(ctrl(LogicalKey.keyO));
      await tester.pump();
      expect(tester.terminalState.containsText('Form help'), isFalse);

      await tester.sendKeyEvent(f1Key);
      await tester.pump();
      expect(tester.terminalState.containsText('Form help'), isTrue);
      expect(
        tester.terminalState.containsText('F1 opens or closes help.'),
        isTrue,
      );
    });
  });

  test('paginated forms show a persistent fixed help affordance', () async {
    await testNocterm('paginated help affordance', size: const Size(100, 24), (
      tester,
    ) async {
      for (final theme in PaginatedFormStructureTheme.values) {
        await tester.pumpComponent(
          PaginatedForm(
            structureTheme: theme,
            onSuccess: (_) => null,
            fieldSets: const [
              FieldSet(
                name: 'Identity',
                children: [TestTextField(label: 'name')],
              ),
            ],
          ),
        );
        expect(
          tester.terminalState.containsText('F1 help'),
          isTrue,
          reason: '$theme should show the fixed help affordance',
        );
      }
    });
  });

  test('rotating forms show a persistent fixed help affordance', () async {
    await testNocterm('rotating help affordance', size: const Size(100, 24), (
      tester,
    ) async {
      for (final theme in RotatingFormStructureTheme.values) {
        await tester.pumpComponent(
          RotatingForm(
            structureTheme: theme,
            onSuccess: (_) => null,
            fieldSets: const [
              FieldSet(
                name: 'Profile',
                children: [TestTextField(label: 'name')],
              ),
            ],
          ),
        );
        expect(
          tester.terminalState.containsText('F1 help'),
          isTrue,
          reason: '$theme should show the fixed help affordance',
        );
      }
    });
  });

  test('navigation mode ignores printable input but lets application chords bubble', () async {
    await testNocterm('navigation capture scope', (tester) async {
      var applicationChordSeen = false;
      await tester.pumpComponent(
        Focusable(
          focused: true,
          onKeyEvent: (event) {
            if (event.logicalKey == LogicalKey.keyR && event.isControlPressed) {
              applicationChordSeen = true;
              return true;
            }
            return false;
          },
          child: SingleForm(
            vimNavigation: true,
            onSuccess: (_) => null,
            children: const [TestTextField(label: 'name')],
          ),
        ),
      );

      await tester.sendKeyEvent(ctrl(LogicalKey.keyX));
      await tester.pump();
      await tester.sendKeyEvent(
        const KeyboardEvent(logicalKey: LogicalKey.keyQ, character: 'q'),
      );
      await tester.pump();
      expect(tester.terminalState.containsText('"q"'), isFalse);

      await tester.sendKeyEvent(ctrl(LogicalKey.keyR));
      await tester.pump();
      expect(applicationChordSeen, isTrue);
    });
  });

  test('navigation mode honors disabled rotating navigation', () async {
    await testNocterm('rotating navigation disabled', (tester) async {
      await tester.pumpComponent(
        RotatingForm(
          rotationEnabled: false,
          onSuccess: (_) => null,
          fieldSets: const [
            FieldSet(
              name: 'One',
              children: [TestTextField(label: 'first')],
            ),
            FieldSet(
              name: 'Two',
              children: [TestTextField(label: 'second')],
            ),
          ],
        ),
      );

      await tester.sendKeyEvent(ctrl(LogicalKey.keyX));
      await tester.sendKeyEvent(
        const KeyboardEvent(logicalKey: LogicalKey.arrowRight),
      );
      await tester.pump();
      expect(tester.terminalState.containsText('> first'), isTrue);
      expect(tester.terminalState.containsText('second'), isFalse);
    });
  });

  test('field explanations compose after the built-in explanation in generated help', () async {
    await testNocterm('field explanation composition', (tester) async {
      await tester.pumpComponent(
        SingleForm(
          onSuccess: (_) => null,
          children: const [
            TextInput(
              label: 'name',
              explanation: 'Must be unique in this workspace.',
            ),
          ],
        ),
      );

      await tester.sendKeyEvent(f1Key);
      await tester.pump();
      expect(tester.terminalState.containsText('name — text'), isTrue);
      expect(
        tester.terminalState.containsText('Must be unique in this workspace.'),
        isTrue,
      );
      // The built-in explanation appears before the application explanation.
      final text = tester.terminalState.getText();
      final builtIn = text.indexOf('Typing edits the exact text answer');
      final application = text.indexOf('Must be unique in this workspace.');
      expect(builtIn, isNonNegative);
      expect(application, greaterThan(builtIn));
    });
  });

  test(
    'long help scrolls in a small terminal while Close remains reachable',
    () async {
      await testNocterm(
        'small terminal scrolling help',
        size: const Size(70, 12),
        (tester) async {
          await tester.pumpComponent(
            SingleForm(
              onSuccess: (_) => null,
              children: [
                const TextInput(label: 'first'),
                const TextInput(label: 'second'),
                const IntegerField(label: 'third', minimum: 0, maximum: 10),
                const CheckboxField(label: 'fourth'),
                Select<String>(
                  label: 'fifth',
                  options: const [
                    ChoiceOption(value: 'a', label: 'Alpha'),
                    ChoiceOption(value: 'b', label: 'Beta'),
                  ],
                ),
                ConfirmField(label: 'sixth'),
                const DateField(label: 'seventh'),
                const ColorInput(label: 'eighth'),
              ],
            ),
          );

          await tester.sendKeyEvent(f1Key);
          await tester.pump();
          expect(tester.terminalState.containsText('Form help'), isTrue);
          // The focused first field is anchored near the top; later content is
          // below the fold in a 12-row terminal.
          expect(tester.terminalState.containsText('first — text'), isTrue);
          expect(tester.terminalState.containsText('eighth'), isFalse);
          expect(tester.terminalState.containsText('[ Close ]'), isTrue);

          await tester.sendKeyEvent(
            const KeyboardEvent(logicalKey: LogicalKey.end),
          );
          await tester.pump();
          expect(tester.terminalState.containsText('Form structure'), isTrue);
          expect(tester.terminalState.containsText('[ Close ]'), isTrue);

          // Scrolling back up reaches the anchored first entry again.
          await tester.sendKeyEvent(
            const KeyboardEvent(logicalKey: LogicalKey.home),
          );
          await tester.pump();
          expect(tester.terminalState.containsText('first — text'), isTrue);

          final close = tester.terminalState.findText('[ Close ]').first;
          await tester.tap(close.x + 1, close.y);
          await tester.pump();
          expect(tester.terminalState.containsText('Form help'), isFalse);
        },
      );
    },
  );
}
