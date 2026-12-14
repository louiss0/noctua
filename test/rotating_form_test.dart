import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

import 'test_fields.dart';

RotatingForm buildRotatingForm(
  SubmissionSuccessHandler<RotatingFormSubmission> onSuccess, {
  List<FieldSet>? fieldSets,
  int initialIndex = 0,
  void Function(RotatingFormChange)? onFormChanged,
}) {
  return RotatingForm(
    onSuccess: onSuccess,
    initialIndex: initialIndex,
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

/// A committed switch takes one extra frame: the outgoing form detaches
/// from the shared controller, then the incoming form mounts and takes
/// focus on the following frame.
Future<void> settleSwitch(NoctermTester tester) => tester.pump();

const _shiftTab = KeyboardEvent(
  logicalKey: LogicalKey.tab,
  modifiers: ModifierKeys(shift: true),
);

/// From the first field, one Shift+Tab reaches the nearest preceding name
/// action. Because name actions are registered in selector order before the
/// body, that is the last visible name in the fixed field-set sequence.
Future<void> focusLastNameAction(NoctermTester tester) async {
  await tester.sendKeyEvent(_shiftTab);
}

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

/// A second sentinel palette for per-field set theme overrides; every role
/// differs from [sentinelThemeData] so a leaked ambient color cannot pass.
TuiThemeData entryThemeData() => TuiThemeData.light.copyWith(
  background: const Color(0xb1b2b3),
  onBackground: const Color(0xb4b5b6),
  surface: const Color(0xb7b8b9),
  onSurface: const Color(0xbabbbc),
  primary: const Color(0xbdbebf),
  onPrimary: const Color(0xc0c1c2),
  secondary: const Color(0xc3c4c5),
  onSecondary: const Color(0xc6c7c8),
  error: const Color(0xc9cacb),
  onError: const Color(0xcccdce),
  success: const Color(0xcfd0d1),
  onSuccess: const Color(0xd2d3d4),
  warning: const Color(0xd5d6d7),
  onWarning: const Color(0xd8d9da),
  outline: const Color(0xdbdcdd),
  outlineVariant: const Color(0xdedfe0),
  selectionColor: const Color(0xe1e2e3),
);

/// Returns the terminal cell at the first occurrence of [text].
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

void main() {
  test(
    'mounts the initial field set and starts focus on its first field',
    () async {
      await testNocterm('initial mount', (tester) async {
        await tester.pumpComponent(buildRotatingForm((_) => null));

        expect(tester.terminalState.containsText('Account'), isTrue);
        expect(tester.terminalState.containsText('Contact'), isTrue);
        expect(tester.terminalState.containsText('> username'), isTrue);
        expect(tester.terminalState.containsText('email'), isFalse);
      });
    },
  );

  test('initialIndex selects the mounted field set', () async {
    await testNocterm('initialIndex', (tester) async {
      await tester.pumpComponent(
        buildRotatingForm((_) => null, initialIndex: 1),
      );

      expect(tester.terminalState.containsText('> email'), isTrue);
      expect(tester.terminalState.containsText('username'), isFalse);
    });
  });

  test('field set names are individual tab actions without previous or next actions', () async {
    await testNocterm('name tab actions', (tester) async {
      await tester.pumpComponent(buildRotatingForm((_) => null));

      expect(tester.terminalState.containsText('[ Account ]'), isTrue);
      expect(tester.terminalState.containsText('[ Contact ]'), isTrue);
      expect(tester.terminalState.containsText('Previous form'), isFalse);
      expect(tester.terminalState.containsText('Next form'), isFalse);

      // Traversal registration order is Account action, Contact action,
      // then fields. From the initial first field, Shift+Tab therefore
      // reaches the Contact name action directly.
      await tester.sendKeyEvent(_shiftTab);
      expect(isUnderlined(tester, '[ Contact ]'), isTrue);
      expect(isUnderlined(tester, '[ Account ]'), isFalse);

      await tester.sendKeyEvent(_shiftTab);
      expect(isUnderlined(tester, '[ Account ]'), isTrue);
      expect(isUnderlined(tester, '[ Contact ]'), isFalse);
    });
  });

  test('submit emits the active form name, index, and values', () async {
    await testNocterm('submission identity', (tester) async {
      RotatingFormSubmission? submission;
      await tester.pumpComponent(
        buildRotatingForm((s) {
          submission = s;
          return null;
        }),
      );

      await tester.enterText('ada');
      // username -> age -> Submit.
      await tester.sendTab();
      await tester.sendArrowUp();
      await tester.sendTab();
      await tester.sendEnter();

      expect(submission, isNotNull);
      expect(submission!.formName, 'Account');
      expect(submission!.formIndex, 0);
      expect(submission!.values, {'username': 'ada', 'age': 19});
    });
  });

  test('switching forms emits only the active form values', () async {
    await testNocterm('active-only values', (tester) async {
      RotatingFormSubmission? submission;
      await tester.pumpComponent(
        buildRotatingForm((s) {
          submission = s;
          return null;
        }),
      );

      // Edit Account, switch to Contact, submit there. Shift+Tab from the
      // first field reaches the Contact name action.
      await tester.enterText('ada');
      await tester.sendKeyEvent(
        const KeyboardEvent(
          logicalKey: LogicalKey.tab,
          modifiers: ModifierKeys(shift: true),
        ),
      );
      await tester.sendEnter(); // Contact name action
      await settleSwitch(tester);

      await tester.enterText('ada@example.com');
      await tester.sendTab();
      await tester.sendEnter(); // Submit

      expect(submission, isNotNull);
      expect(submission!.formName, 'Contact');
      expect(submission!.formIndex, 1);
      expect(submission!.values, {'email': 'ada@example.com'});
    });
  });

  test('switching away and back restores initial field values', () async {
    await testNocterm('state reset', (tester) async {
      await tester.pumpComponent(buildRotatingForm((_) => null));

      await tester.enterText('ada');
      await tester.sendTab();
      await tester.sendArrowUp(); // age -> 19

      // Go to Contact through its name action. Focus is on age, so two
      // Shift+Tabs back reach Contact (age -> username -> Contact).
      for (var i = 0; i < 2; i++) {
        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.tab,
            modifiers: ModifierKeys(shift: true),
          ),
        );
      }
      await tester.sendEnter();
      await settleSwitch(tester);
      expect(tester.terminalState.containsText('> email'), isTrue);

      for (var i = 0; i < 2; i++) {
        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.tab,
            modifiers: ModifierKeys(shift: true),
          ),
        );
      }
      await tester.sendEnter();
      await settleSwitch(tester);

      expect(tester.terminalState.containsText('> username'), isTrue);
      expect(tester.terminalState.containsText('""'), isTrue);
      expect(tester.terminalState.containsText('< 18 >'), isTrue);
      expect(tester.terminalState.containsText('"ada"'), isFalse);
    });
  });

  test('Enter commits the focused name action', () async {
    await testNocterm('name enter commit', (tester) async {
      final changes = <RotatingFormChange>[];
      await tester.pumpComponent(
        buildRotatingForm((_) => null, onFormChanged: changes.add),
      );

      await focusLastNameAction(tester);
      expect(isUnderlined(tester, '[ Contact ]'), isTrue);
      await tester.sendEnter();
      await settleSwitch(tester);

      expect(tester.terminalState.containsText('> email'), isTrue);
      expect(changes, hasLength(1));
      expect(changes.single.previousIndex, 0);
      expect(changes.single.activeIndex, 1);
      expect(changes.single.activeName, 'Contact');
    });
  });

  test('Space commits the focused name action', () async {
    await testNocterm('name space commit', (tester) async {
      await tester.pumpComponent(buildRotatingForm((_) => null));

      await focusLastNameAction(tester);
      await tester.sendKey(LogicalKey.space);
      await settleSwitch(tester);

      expect(tester.terminalState.containsText('> email'), isTrue);
    });
  });

  test('arrow keys neither move name focus nor commit a switch', () async {
    await testNocterm('name arrows inert', (tester) async {
      var changes = 0;
      await tester.pumpComponent(
        buildRotatingForm((_) => null, onFormChanged: (_) => changes++),
      );

      await focusLastNameAction(tester);
      expect(isUnderlined(tester, '[ Contact ]'), isTrue);

      await tester.sendArrowRight();
      await tester.sendArrowLeft();

      expect(isUnderlined(tester, '[ Contact ]'), isTrue);
      expect(tester.terminalState.containsText('username'), isTrue);
      expect(tester.terminalState.containsText('email'), isFalse);
      expect(changes, 0);
    });
  });

  test('activating the focused active name action is a no-op', () async {
    await testNocterm('active name keyboard no-op', (tester) async {
      var changes = 0;
      await tester.pumpComponent(
        buildRotatingForm((_) => null, onFormChanged: (_) => changes++),
      );

      await tester.enterText('ada');
      await focusLastNameAction(tester); // Contact
      await tester.sendKeyEvent(_shiftTab); // Account
      expect(isUnderlined(tester, '[ Account ]'), isTrue);

      await tester.sendEnter();
      await settleSwitch(tester);

      expect(changes, 0);
      expect(tester.terminalState.containsText('username'), isTrue);
      expect(tester.terminalState.containsText('"ada"'), isTrue);
      expect(tester.terminalState.containsText('email'), isFalse);
    });
  });

  test(
    'long name strips scroll horizontally to reveal the focused action',
    () async {
      await testNocterm('strip scrolling', (tester) async {
        const names = [
          'Alpha workflow',
          'Beta workflow',
          'Gamma workflow',
          'Delta workflow',
          'Epsilon workflow',
          'Zeta workflow',
        ];
        await tester.pumpComponent(
          RotatingForm(
            onSuccess: (_) => null,
            fieldSets: [
              for (final name in names)
                FieldSet(
                  name: name,
                  children: const [TestTextField(label: 'field')],
                ),
            ],
          ),
        );

        // Shift+Tab from the first field focuses Zeta, the last registered
        // name action. The strip must scroll so that focused action stays
        // visible even though it initially overflows the available width.
        await focusLastNameAction(tester);
        await tester.pump();

        expect(isUnderlined(tester, '[ Zeta workflow ]'), isTrue);
        expect(
          tester.terminalState.containsText('Zeta workflow'),
          isTrue,
          reason: 'focused name should be scrolled into view',
        );
      });
    },
  );

  test('long name strips initially reveal the active name action', () async {
    await testNocterm('strip initial active visibility', (tester) async {
      const names = [
        'Alpha workflow',
        'Beta workflow',
        'Gamma workflow',
        'Delta workflow',
        'Epsilon workflow',
        'Zeta workflow',
      ];
      await tester.pumpComponent(
        RotatingForm(
          initialIndex: names.length - 1,
          onSuccess: (_) => null,
          fieldSets: [
            for (final name in names)
              FieldSet(
                name: name,
                children: const [TestTextField(label: 'field')],
              ),
          ],
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(tester.terminalState.containsText('[ Zeta workflow ]'), isTrue);
    });
  });

  test(
    'long unicode name strips measure terminal cells when scrolling',
    () async {
      await testNocterm('strip unicode scrolling', (tester) async {
        const names = [
          '\u{4e00}\u{4e8c}\u{4e09}\u{4e94} workflow',
          'Alpha workflow',
          'Beta workflow',
          'Gamma workflow',
          'Delta workflow',
          '\u{4e94}\u{516d}\u{4e03}\u{516b} workflow',
        ];
        await tester.pumpComponent(
          RotatingForm(
            initialIndex: names.length - 1,
            onSuccess: (_) => null,
            fieldSets: [
              for (final name in names)
                FieldSet(
                  name: name,
                  children: const [TestTextField(label: 'field')],
                ),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(
          tester.terminalState.containsText(
            '[ \u{4e94}\u{516d}\u{4e03}\u{516b} workflow ]',
          ),
          isTrue,
        );
      });
    },
  );

  group('validation', () {
    Future<Object?> mountError(Component component) async {
      Object? error;
      await testNocterm('mount error', (tester) async {
        try {
          await tester.pumpComponent(component);
        } catch (e) {
          error = e;
        }
        expect(error, isNotNull);
      });
      return error;
    }

    test('requires at least one field set', () async {
      final error = await mountError(
        RotatingForm(onSuccess: (_) => null, fieldSets: const []),
      );
      expect(error, isA<ArgumentError>());
    });

    test('rejects blank field set names', () async {
      final error = await mountError(
        RotatingForm(
          onSuccess: (_) => null,
          fieldSets: const [
            FieldSet(
              name: '   ',
              children: [TestTextField(label: 'f')],
            ),
          ],
        ),
      );
      expect(error, isA<ArgumentError>());
    });

    test('rejects duplicate field set names', () async {
      final error = await mountError(
        RotatingForm(
          onSuccess: (_) => null,
          fieldSets: const [
            FieldSet(
              name: 'Account',
              children: [TestTextField(label: 'a')],
            ),
            FieldSet(
              name: 'Account',
              children: [TestTextField(label: 'b')],
            ),
          ],
        ),
      );
      expect(error, isA<ArgumentError>());
      expect(error.toString(), contains('Account'));
    });

    test('rejects field set names that collide after trimming', () async {
      final error = await mountError(
        RotatingForm(
          onSuccess: (_) => null,
          fieldSets: const [
            FieldSet(
              name: 'Account',
              children: [TestTextField(label: 'a')],
            ),
            FieldSet(
              name: ' Account ',
              children: [TestTextField(label: 'b')],
            ),
          ],
        ),
      );
      expect(error, isA<ArgumentError>());
    });

    test('trims field set names for display and submission', () async {
      RotatingFormSubmission? submission;
      await testNocterm('trimmed names', (tester) async {
        await tester.pumpComponent(
          RotatingForm(
            onSuccess: (s) {
              submission = s;
              return null;
            },
            fieldSets: const [
              FieldSet(
                name: '  Solo  ',
                children: [TestTextField(label: 'f')],
              ),
            ],
          ),
        );

        expect(tester.terminalState.containsText('Solo'), isTrue);

        await tester.sendTab(); // field -> Submit (single field set)
        await tester.sendEnter();
        expect(submission, isNotNull);
        expect(submission!.formName, 'Solo');
      });
    });

    test('treats field set names as case-sensitive', () async {
      await testNocterm('case-sensitive names', (tester) async {
        await tester.pumpComponent(
          RotatingForm(
            onSuccess: (_) => null,
            fieldSets: const [
              FieldSet(
                name: 'Account',
                children: [TestTextField(label: 'a')],
              ),
              FieldSet(
                name: 'account',
                children: [TestTextField(label: 'b')],
              ),
            ],
          ),
        );
        expect(tester.terminalState.containsText('Account'), isTrue);
        expect(tester.terminalState.containsText('account'), isTrue);
      });
    });

    test('rejects an out-of-range initialIndex', () async {
      for (final index in [-1, 2]) {
        final error = await mountError(
          RotatingForm(
            onSuccess: (_) => null,
            initialIndex: index,
            fieldSets: const [
              FieldSet(
                name: 'One',
                children: [TestTextField(label: 'a')],
              ),
              FieldSet(
                name: 'Two',
                children: [TestTextField(label: 'b')],
              ),
            ],
          ),
        );
        expect(error, isA<ArgumentError>());
      }
    });

    test('requires each field set to contain a direct field', () async {
      for (final children in <List<Component>>[
        const [],
        const [Text('just a note')],
        const [
          Padding(
            padding: EdgeInsets.zero,
            child: TestTextField(label: 'nested'),
          ),
        ],
      ]) {
        final error = await mountError(
          RotatingForm(
            onSuccess: (_) => null,
            fieldSets: [FieldSet(name: 'Empty', children: children)],
          ),
        );
        expect(error, isA<ArgumentError>());
      }
    });

    test('rejects duplicate labels within one field set', () async {
      final error = await mountError(
        RotatingForm(
          onSuccess: (_) => null,
          fieldSets: const [
            FieldSet(
              name: 'Account',
              children: [
                TestTextField(label: 'name'),
                TestTextField(label: 'name'),
              ],
            ),
          ],
        ),
      );
      expect(error, isA<ArgumentError>());
      expect(error.toString(), contains('name'));
    });

    test('allows duplicate labels across different fieldSets', () async {
      RotatingFormSubmission? submission;
      await testNocterm('cross-field set labels', (tester) async {
        await tester.pumpComponent(
          RotatingForm(
            onSuccess: (s) {
              submission = s;
              return null;
            },
            fieldSets: const [
              FieldSet(
                name: 'First',
                children: [TestTextField(label: 'answer')],
              ),
              FieldSet(
                name: 'Second',
                children: [TestTextField(label: 'answer')],
              ),
            ],
          ),
        );

        // The shared label must not collide while switching: the outgoing
        // form unregisters before the incoming one registers. From the
        // field, one Shift+Tab reaches the Second name action.
        await tester.sendKeyEvent(_shiftTab);
        await tester.sendEnter(); // Second name action
        await settleSwitch(tester);
        expect(tester.terminalState.containsText('> answer'), isTrue);

        await tester.enterText('second');
        await tester.sendTab();
        await tester.sendEnter();
        expect(submission, isNotNull);
        expect(submission!.formName, 'Second');
        expect(submission!.values, {'answer': 'second'});
      });
    });

    test('rejects changed fieldSets after mount', () async {
      await testNocterm('fieldSets fixed', (tester) async {
        // Frame-time build errors are reported through NoctermError rather
        // than thrown to the caller, so capture them for assertion.
        final reported = <Object>[];
        final previousHandler = NoctermError.onError;
        NoctermError.onError = (details) => reported.add(details.exception);
        try {
          await tester.pumpComponent(
            _FieldSetsHarness(
              first: const [
                FieldSet(
                  name: 'One',
                  children: [TestTextField(label: 'a')],
                ),
              ],
              second: const [
                FieldSet(
                  name: 'Two',
                  children: [TestTextField(label: 'b')],
                ),
              ],
            ),
          );
          expect(tester.terminalState.containsText('One'), isTrue);

          tester.findState<_FieldSetsHarnessState>().swapFieldSets();
          await tester.pump();
        } finally {
          NoctermError.onError = previousHandler;
        }

        expect(reported.whereType<StateError>().isNotEmpty, isTrue);
      });
    });

    test(
      'field set layout is part of the fixed field set configuration',
      () async {
        await testNocterm('field set layout fixed', (tester) async {
          final reported = <Object>[];
          final previousHandler = NoctermError.onError;
          NoctermError.onError = (details) => reported.add(details.exception);
          try {
            await tester.pumpComponent(
              _FieldSetsHarness(
                first: const [
                  FieldSet(
                    name: 'One',
                    children: [TestTextField(label: 'a')],
                  ),
                ],
                second: const [
                  FieldSet(
                    name: 'One',
                    layout: FormLayout(spacing: null),
                    children: [TestTextField(label: 'a')],
                  ),
                ],
              ),
            );
            tester.findState<_FieldSetsHarnessState>().swapFieldSets();
            await tester.pump();
          } finally {
            NoctermError.onError = previousHandler;
          }
          expect(reported.whereType<StateError>().isNotEmpty, isTrue);
        });
      },
    );

    test('single field set keeps its name as an inert action', () async {
      await testNocterm('single field set shell', (tester) async {
        await tester.pumpComponent(
          RotatingForm(
            onSuccess: (_) => null,
            fieldSets: const [
              FieldSet(
                name: 'Only',
                children: [TestTextField(label: 'field')],
              ),
            ],
          ),
        );

        await tester.enterText('x');
        await tester.sendKeyEvent(_shiftTab);
        expect(isUnderlined(tester, '[ Only ]'), isTrue);

        await tester.sendEnter();
        await tester.pump();
        expect(tester.terminalState.containsText('"x"'), isTrue);
        expect(tester.terminalState.containsText('Previous form'), isFalse);
        expect(tester.terminalState.containsText('Next form'), isFalse);
      });
    });

    test('field set bodies accept presentation and flex children', () async {
      final reported = <Object>[];
      final previousHandler = NoctermError.onError;
      NoctermError.onError = (details) => reported.add(details.exception);
      try {
        await testNocterm('layout children', size: const Size(80, 24), (
          tester,
        ) async {
          await tester.pumpComponent(
            RotatingForm(
              onSuccess: (_) => null,
              fieldSets: [
                FieldSet(
                  name: 'A',
                  children: [
                    const FormNote('a helpful note'),
                    const TestTextField(label: 'field'),
                    const Spacer(),
                    const TestTextField(label: 'other'),
                  ],
                ),
              ],
            ),
          );
          await tester.pump();

          expect(tester.terminalState.containsText('a helpful note'), isTrue);
          expect(tester.terminalState.containsText('> field'), isTrue);
          expect(tester.terminalState.containsText('other'), isTrue);
        });
      } finally {
        NoctermError.onError = previousHandler;
      }
      expect(reported.isEmpty, isTrue, reason: 'frame errors: $reported');
    });
  });

  group('onFormChanged', () {
    test('fires only for committed transitions, after the switch', () async {
      final changes = <RotatingFormChange>[];
      await testNocterm('change events', (tester) async {
        await tester.pumpComponent(
          buildRotatingForm((_) => null, onFormChanged: changes.add),
        );
        expect(
          changes.isEmpty,
          isTrue,
          reason: 'no event for the initial form',
        );

        // Commit Contact through its keyboard-focused name action.
        await tester.sendKeyEvent(_shiftTab); // -> Contact name action
        await tester.sendEnter();
        await settleSwitch(tester);
        expect(changes, hasLength(1));
        expect(changes.single.previousIndex, 0);
        expect(changes.single.activeIndex, 1);
        expect(changes.single.activeName, 'Contact');
        expect(tester.terminalState.containsText('> email'), isTrue);

        // Commit Account through its name action: two Shift+Tabs from the
        // email field pass Contact and reach Account.
        await tester.sendKeyEvent(_shiftTab);
        await tester.sendKeyEvent(_shiftTab);
        await tester.sendEnter();
        await settleSwitch(tester);
        expect(changes, hasLength(2));
        expect(changes.last.previousIndex, 1);
        expect(changes.last.activeIndex, 0);
        expect(changes.last.activeName, 'Account');
      });
    });

    test('committing the already-active form emits no change', () async {
      final changes = <RotatingFormChange>[];
      await testNocterm('no-op commit', (tester) async {
        await tester.pumpComponent(
          buildRotatingForm((_) => null, onFormChanged: changes.add),
        );

        // Edit the active form, then commit its focused name action: the
        // no-op must neither emit a change nor destroy the edit.
        await tester.enterText('ada');
        await focusLastNameAction(tester); // Contact
        await tester.sendKeyEvent(_shiftTab); // Account
        await tester.sendEnter();
        await settleSwitch(tester);

        expect(changes.isEmpty, isTrue);
        // Focus stays on the active name action and the edited value survives.
        expect(isUnderlined(tester, '[ Account ]'), isTrue);
        expect(tester.terminalState.containsText('"ada"'), isTrue);
      });
    });
  });

  group('submission details', () {
    test('emitted values are fixed at activation', () async {
      RotatingFormSubmission? submission;
      await testNocterm('fixed values', (tester) async {
        await tester.pumpComponent(
          buildRotatingForm((s) {
            submission = s;
            return null;
          }),
        );

        await tester.enterText('ada');
        // Name actions are registered before the body, so traversal from
        // username proceeds through age and then Submit.
        await tester.sendTab(); // -> age
        await tester.sendTab(); // -> Submit
        await tester.sendEnter();

        expect(submission, isNotNull);
        expect(submission!.values['username'], 'ada');

        // Edit the field after submission; the emitted map must not
        // reflect later edits.
        await tester.sendKeyEvent(_shiftTab); // Submit -> age
        await tester.sendKeyEvent(_shiftTab); // age -> username
        await tester.enterText('X');
        await tester.pump();

        expect(submission!.values['username'], 'ada');
      });
    });
  });

  group('per-field set overrides', () {
    RotatingForm themedEntriesForm({
      SubmissionSuccessHandler<RotatingFormSubmission>? onSuccess,
      void Function(RotatingFormChange)? onFormChanged,
      String submitLabel = 'Submit',
      RotatingFormStructureTheme structureTheme =
          RotatingFormStructureTheme.minimal,
      RotatingFormWidth width = RotatingFormWidth.full,
    }) {
      return RotatingForm(
        onSuccess: onSuccess ?? (_) => null,
        onFormChanged: onFormChanged,
        submitLabel: submitLabel,
        structureTheme: structureTheme,
        width: width,
        fieldSets: [
          const FieldSet(
            name: 'Plain',
            children: [TestTextField(label: 'plainField')],
          ),
          FieldSet(
            name: 'Themed',
            theme: entryThemeData(),
            submitLabel: 'Finish',
            structureTheme: RotatingFormStructureTheme.inverseBands,
            width: RotatingFormWidth.compact,
            children: const [TestTextField(label: 'themedField')],
          ),
        ],
      );
    }

    Future<void> switchToThemed(NoctermTester tester) async {
      // From the first field, the Themed name action is one Shift+Tab away.
      await tester.sendKeyEvent(_shiftTab);
      await tester.sendEnter();
      await settleSwitch(tester);
    }

    test('per-field set submitLabel overrides the rotating default', () async {
      await testNocterm('field set submit label', (tester) async {
        await tester.pumpComponent(themedEntriesForm());
        expect(tester.terminalState.containsText('[ Submit ]'), isTrue);

        await switchToThemed(tester);
        expect(tester.terminalState.containsText('[ Finish ]'), isTrue);
        expect(tester.terminalState.containsText('[ Submit ]'), isFalse);
      });
    });

    test(
      'rotating-level submitLabel applies when fieldSets do not override',
      () async {
        await testNocterm('rotating submit label', (tester) async {
          await tester.pumpComponent(
            RotatingForm(
              onSuccess: (_) => null,
              submitLabel: 'Send',
              fieldSets: const [
                FieldSet(
                  name: 'A',
                  children: [TestTextField(label: 'a')],
                ),
                FieldSet(
                  name: 'B',
                  children: [TestTextField(label: 'b')],
                ),
              ],
            ),
          );
          expect(tester.terminalState.containsText('[ Send ]'), isTrue);
        });
      },
    );

    test(
      'per-field set theme wraps only the active body, not the shell',
      () async {
        final ambient = sentinelThemeData();
        final entryTheme = entryThemeData();
        await testNocterm('field set theme scope', size: const Size(100, 30), (
          tester,
        ) async {
          await tester.pumpComponent(
            TuiTheme(data: ambient, child: themedEntriesForm()),
          );

          // On the unthemed field set the focused field uses the ambient
          // primary role.
          var state = tester.terminalState;
          expect(cellAtText(state, '""').style.color, ambient.primary);

          await switchToThemed(tester);
          state = tester.terminalState;

          // The themed field set's focused field uses the field set theme's
          // primary role.
          expect(cellAtText(state, '""').style.color, entryTheme.primary);

          // The navigation shell still uses the ambient theme. Themed
          // uses inverseBands, so the active name sits on the accent band
          // as an ambient.primary/onPrimary chip, while the inactive name
          // uses the ambient onPrimary/primary pair.
          final activeName = cellAtText(state, 'Themed');
          expect(activeName.style.backgroundColor, ambient.onPrimary);
          expect(activeName.style.color, ambient.primary);

          final inactiveName = cellAtText(state, 'Plain');
          expect(inactiveName.style.color, ambient.onPrimary);
          expect(inactiveName.style.backgroundColor, ambient.primary);
        });
      },
    );

    test('fieldSets without a theme inherit the ambient theme', () async {
      final ambient = sentinelThemeData();
      await testNocterm('ambient inheritance', (tester) async {
        await tester.pumpComponent(
          TuiTheme(
            data: ambient,
            child: RotatingForm(
              onSuccess: (_) => null,
              fieldSets: const [
                FieldSet(
                  name: 'A',
                  children: [TestTextField(label: 'a')],
                ),
                FieldSet(
                  name: 'B',
                  children: [TestTextField(label: 'b')],
                ),
              ],
            ),
          ),
        );
        await tester.sendKeyEvent(_shiftTab);
        await tester.sendEnter();
        await settleSwitch(tester);

        expect(
          cellAtText(tester.terminalState, '""').style.color,
          ambient.primary,
        );
      });
    });

    test(
      'inverseBands traversal returns to the name actions after Submit',
      () async {
        await testNocterm('inverse bands traversal', (tester) async {
          await tester.pumpComponent(themedEntriesForm());
          await switchToThemed(tester);

          // inverseBands has no bottom rotation actions. From the themed
          // field, Tab reaches Submit and then wraps to the first name action.
          await tester.sendTab(); // themedField -> Submit
          await tester.sendTab(); // Submit -> Plain name action
          expect(isUnderlined(tester, '[ Plain ]'), isTrue);
          await tester.sendEnter();
          await settleSwitch(tester);

          expect(tester.terminalState.containsText('> plainField'), isTrue);
        });
      },
    );

    test('per-field set width override resizes the shell on switch', () async {
      await testNocterm('field set width override', (tester) async {
        await tester.pumpComponent(themedEntriesForm());

        int activeNameX(String label) =>
            tester.terminalState.findText('[ $label ]').first.x;

        final fullX = activeNameX('Plain');
        await switchToThemed(tester);
        final compactX = activeNameX('Themed');

        // compact is 60% of the width, centered, so the shell's leading
        // edge and name actions move right.
        expect(compactX, greaterThan(fullX));
      });
    });
  });

  group('structure themes and width', () {
    RotatingForm themedForm({
      RotatingFormStructureTheme structureTheme =
          RotatingFormStructureTheme.minimal,
      RotatingFormWidth width = RotatingFormWidth.full,
    }) {
      return RotatingForm(
        onSuccess: (_) => null,
        structureTheme: structureTheme,
        width: width,
        fieldSets: const [
          FieldSet(
            name: 'Alpha',
            children: [TestTextField(label: 'a')],
          ),
          FieldSet(
            name: 'Beta',
            children: [TestTextField(label: 'b')],
          ),
        ],
      );
    }

    test(
      'top-control themes share the selector-first traversal order',
      () async {
        for (final theme in [
          RotatingFormStructureTheme.cardShell,
          RotatingFormStructureTheme.modalFrame,
        ]) {
          await testNocterm('traversal ${theme.name}', (tester) async {
            await tester.pumpComponent(themedForm(structureTheme: theme));

            // Same order as minimal: the name actions precede fields, so
            // one Shift+Tab from the first field reaches the trailing Beta
            // name action and Enter commits it.
            await focusLastNameAction(tester);
            expect(isUnderlined(tester, '[ Beta ]'), isTrue);
            await tester.sendEnter();
            await settleSwitch(tester);

            expect(tester.terminalState.containsText('> b'), isTrue);
          });
        }
      },
    );

    test('all four structure themes render the shell', () async {
      for (final theme in RotatingFormStructureTheme.values) {
        await testNocterm('theme ${theme.name}', (tester) async {
          await tester.pumpComponent(themedForm(structureTheme: theme));
          final state = tester.terminalState;
          expect(state.containsText('[ Alpha ]'), isTrue);
          expect(state.containsText('[ Beta ]'), isTrue);
          expect(state.containsText('Previous form'), isFalse);
          expect(state.containsText('Next form'), isFalse);
          expect(state.containsText('> a'), isTrue);
        });
      }
    });

    test(
      'every structure/width combination switches without stale body cells',
      () async {
        for (final theme in RotatingFormStructureTheme.values) {
          for (final width in RotatingFormWidth.values) {
            await testNocterm('switch ${theme.name}/${width.name}', (
              tester,
            ) async {
              await tester.pumpComponent(
                themedForm(structureTheme: theme, width: width),
              );
              expect(tester.terminalState.containsText('> a'), isTrue);

              final beta = tester.terminalState.findText('[ Beta ]').first;
              await tester.tap(beta.x + 2, beta.y);
              await settleSwitch(tester);

              final state = tester.terminalState;
              expect(state.containsText('> b'), isTrue);
              expect(
                state.containsText('> a'),
                isFalse,
                reason:
                    'the outgoing body must not remain visible after '
                    'switching ${theme.name}/${width.name}',
              );
              expect(state.containsText('[ Alpha ]'), isTrue);
              expect(state.containsText('[ Beta ]'), isTrue);
            });
          }
        }
      },
    );

    test('width fractions size the shell', () async {
      int betaX(NoctermTester tester) =>
          tester.terminalState.findText('[ Beta ]').first.x;

      final xs = <RotatingFormWidth, int>{};
      for (final width in RotatingFormWidth.values) {
        await testNocterm('width ${width.name}', (tester) async {
          await tester.pumpComponent(themedForm(width: width));
          xs[width] = betaX(tester);
        });
      }

      expect(
        xs[RotatingFormWidth.compact]!,
        greaterThan(xs[RotatingFormWidth.wide]!),
      );
      expect(
        xs[RotatingFormWidth.wide]!,
        greaterThan(xs[RotatingFormWidth.full]!),
      );
    });

    test('card shell uses surface fill with an outline border', () async {
      final ambient = sentinelThemeData();
      await testNocterm('card shell colors', (tester) async {
        await tester.pumpComponent(
          TuiTheme(
            data: ambient,
            child: themedForm(
              structureTheme: RotatingFormStructureTheme.cardShell,
            ),
          ),
        );
        final state = tester.terminalState;

        final corner = cellAtText(state, '╭');
        expect(corner.style.color, ambient.outline);
        expect(corner.style.backgroundColor, ambient.surface);

        // An unfocused inactive name action inside the card pairs onSurface
        // text on the surface fill.
        final action = cellAtText(state, '[ Beta ]');
        expect(action.style.color, ambient.onSurface);
        expect(action.style.backgroundColor, ambient.surface);
      });
    });

    test('modal frame uses a primary double border', () async {
      final ambient = sentinelThemeData();
      await testNocterm('modal frame colors', (tester) async {
        await tester.pumpComponent(
          TuiTheme(
            data: ambient,
            child: themedForm(
              structureTheme: RotatingFormStructureTheme.modalFrame,
            ),
          ),
        );
        final state = tester.terminalState;

        final corner = cellAtText(state, '╔');
        expect(corner.style.color, ambient.primary);
        expect(corner.style.backgroundColor, ambient.surface);
      });
    });

    test('inverse bands paint a primary top band from ambient roles', () async {
      final ambient = sentinelThemeData();
      await testNocterm('inverse bands colors', (tester) async {
        await tester.pumpComponent(
          TuiTheme(
            data: ambient,
            child: themedForm(
              structureTheme: RotatingFormStructureTheme.inverseBands,
            ),
          ),
        );
        final state = tester.terminalState;

        final nameMatch = state.findText('Alpha').first;
        final name = state.getCellAt(nameMatch.x, nameMatch.y)!;
        expect(name.style.color, ambient.primary);
        expect(name.style.backgroundColor, ambient.onPrimary);

        // An unpainted cell in the top band still carries the primary fill.
        final bandCell = state.getCellAt(
          state.size.width.toInt() - 1,
          nameMatch.y,
        )!;
        expect(bandCell.style.backgroundColor, ambient.primary);
      });
    });
  });

  group('mouse', () {
    test('clicking a different name commits immediately', () async {
      final changes = <RotatingFormChange>[];
      await testNocterm('name tap', (tester) async {
        await tester.pumpComponent(
          buildRotatingForm((_) => null, onFormChanged: changes.add),
        );

        final match = tester.terminalState.findText('Contact').first;
        await tester.tap(match.x, match.y);
        await settleSwitch(tester);

        expect(tester.terminalState.containsText('> email'), isTrue);
        expect(changes, hasLength(1));
        expect(changes.single.activeName, 'Contact');
      });
    });

    test('clicking the active name is a no-op', () async {
      var changes = 0;
      await testNocterm('active name tap', (tester) async {
        await tester.pumpComponent(
          buildRotatingForm((_) => null, onFormChanged: (_) => changes++),
        );

        final match = tester.terminalState.findText('Account').first;
        await tester.tap(match.x, match.y);
        await settleSwitch(tester);

        expect(changes, 0);
        expect(tester.terminalState.containsText('> username'), isTrue);
      });
    });

    test('name actions and Submit are clickable', () async {
      RotatingFormSubmission? submission;
      await testNocterm('action taps', (tester) async {
        await tester.pumpComponent(
          buildRotatingForm((s) {
            submission = s;
            return null;
          }),
        );

        // Tap the Contact name action.
        var match = tester.terminalState.findText('[ Contact ]').first;
        await tester.tap(match.x + 2, match.y);
        await settleSwitch(tester);
        expect(tester.terminalState.containsText('> email'), isTrue);

        // Tap the Account name action.
        match = tester.terminalState.findText('[ Account ]').first;
        await tester.tap(match.x + 2, match.y);
        await settleSwitch(tester);
        expect(tester.terminalState.containsText('> username'), isTrue);

        // Tap Submit.
        match = tester.terminalState.findText('[ Submit ]').first;
        await tester.tap(match.x + 2, match.y);
        await tester.pump();
        expect(submission, isNotNull);
        expect(submission!.formName, 'Account');
      });
    });
  });

  group('rotationEnabled interaction lock', () {
    test('keeps name actions visible while blocking mouse and traversal switches when false', () async {
      await testNocterm('rotation lock', (tester) async {
        late final _RotationLockHarnessState harness;
        await tester.pumpComponent(
          _RotationLockHarness(onStateReady: (state) => harness = state),
        );

        await tester.enterText('Ada');
        await tester.pump();

        final state = tester.terminalState;
        expect(state.containsText('[ Account ]'), isTrue);
        expect(state.containsText('[ Contact ]'), isTrue);
        expect(state.containsText('Previous form'), isFalse);
        expect(state.containsText('Next form'), isFalse);

        // Mouse tap on the Contact name action is ignored.
        var match = tester.terminalState.findText('[ Contact ]').first;
        await tester.tap(match.x + 1, match.y);
        await settleSwitch(tester);
        expect(tester.terminalState.containsText('> username'), isTrue);

        // Both names are skipped during traversal while rotation is locked,
        // so neither can receive the keyboard focus needed to commit.
        await tester.sendKeyEvent(_shiftTab);
        expect(isUnderlined(tester, '[ Account ]'), isFalse);
        expect(isUnderlined(tester, '[ Contact ]'), isFalse);
        await tester.sendEnter();
        await settleSwitch(tester);
        expect(tester.terminalState.containsText('email'), isFalse);
        expect(tester.terminalState.containsText('Ada'), isTrue);

        // Re-enable rotation and verify switching works again.
        harness.setRotationEnabled(true);
        await tester.pump();
        match = tester.terminalState.findText('[ Contact ]').first;
        await tester.tap(match.x + 1, match.y);
        await settleSwitch(tester);
        expect(tester.terminalState.containsText('> email'), isTrue);
      });
    });
  });
}

class _RotationLockHarness extends StatefulComponent {
  const _RotationLockHarness({required this.onStateReady});

  final void Function(_RotationLockHarnessState state) onStateReady;

  @override
  State<_RotationLockHarness> createState() => _RotationLockHarnessState();
}

class _RotationLockHarnessState extends State<_RotationLockHarness> {
  var _rotationEnabled = false;

  @override
  void initState() {
    super.initState();
    component.onStateReady(this);
  }

  void setRotationEnabled(bool enabled) {
    setState(() => _rotationEnabled = enabled);
  }

  @override
  Component build(BuildContext context) {
    return RotatingForm(
      rotationEnabled: _rotationEnabled,
      onSuccess: (_) => null,
      fieldSets: const [
        FieldSet(
          name: 'Account',
          children: [TextInput(label: 'username')],
        ),
        FieldSet(
          name: 'Contact',
          children: [TextInput(label: 'email')],
        ),
      ],
    );
  }
}

/// Rebuilds a [RotatingForm] with a swapped field set list so tests can verify
/// that fieldSets are fixed after mount.
class _FieldSetsHarness extends StatefulComponent {
  const _FieldSetsHarness({required this.first, required this.second});

  final List<FieldSet> first;
  final List<FieldSet> second;

  @override
  State<_FieldSetsHarness> createState() => _FieldSetsHarnessState();
}

class _FieldSetsHarnessState extends State<_FieldSetsHarness> {
  var _useSecond = false;

  void swapFieldSets() {
    setState(() => _useSecond = true);
  }

  @override
  Component build(BuildContext context) {
    return RotatingForm(
      onSuccess: (_) => null,
      fieldSets: _useSecond ? component.second : component.first,
    );
  }
}
