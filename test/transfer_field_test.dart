import 'package:nocterm/nocterm.dart' hide isEmpty;
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

Future<void> sendCtrlU(NoctermTester tester) {
  return tester.sendKeyEvent(
    const KeyboardEvent(
      logicalKey: LogicalKey.keyU,
      modifiers: ModifierKeys(ctrl: true),
    ),
  );
}

Future<void> sendCtrlX(NoctermTester tester) {
  return tester.sendKeyEvent(
    const KeyboardEvent(
      logicalKey: LogicalKey.keyX,
      modifiers: ModifierKeys(ctrl: true),
    ),
  );
}

Map<String, List<TransferOption<String>>> transferTestLists() => {
  'Inbox': [
    const TransferOption(value: 'alpha', label: 'Alpha'),
    const TransferOption(value: 'beta', label: 'Beta'),
  ],
  'Doing': [const TransferOption(value: 'gamma', label: 'Gamma')],
  'Done': const [],
};

void main() {
  group('multi-list partition editing', () {
    test(
      'is initially unanswered and Enter transfers through the target picker',
      () async {
        await testNocterm('transfer initial', size: const Size(80, 24), (
          tester,
        ) async {
          await tester.pumpComponent(
            TransferField<String>(label: 'work', lists: transferTestLists()),
          );

          final state = tester.findState<TransferFieldState<String>>();
          expect(state.values, isNull);
          expect(tester.terminalState.containsText('Inbox (2)'), isTrue);
          expect(tester.terminalState.containsText('Doing (1)'), isTrue);
          expect(tester.terminalState.containsText('Done (0)'), isTrue);

          await tester.sendEnter();
          expect(tester.terminalState.containsText('Move 1 item to'), isTrue);
          await tester.sendEnter();

          expect(state.values, {
            'Inbox': ['beta'],
            'Doing': ['alpha', 'gamma'],
            'Done': <String>[],
          });
        });
      },
    );

    test(
      'arrow keys choose a destination and Escape cancels targeting',
      () async {
        await testNocterm('transfer target picker', size: const Size(80, 24), (
          tester,
        ) async {
          await tester.pumpComponent(
            TransferField<String>(label: 'work', lists: transferTestLists()),
          );
          final state = tester.findState<TransferFieldState<String>>();

          await tester.sendEnter();
          await tester.sendKey(LogicalKey.escape);
          expect(state.values, isNull);
          expect(tester.terminalState.containsText('Move 1 item to'), isFalse);

          await tester.sendEnter();
          await tester.sendArrowDown();
          await tester.sendEnter();
          expect(state.values, {
            'Inbox': ['beta'],
            'Doing': ['gamma'],
            'Done': ['alpha'],
          });
        });
      },
    );

    test(
      'global marks can span source lists and move to one destination',
      () async {
        await testNocterm('transfer global batch', size: const Size(80, 24), (
          tester,
        ) async {
          await tester.pumpComponent(
            TransferField<String>(label: 'work', lists: transferTestLists()),
          );
          final state = tester.findState<TransferFieldState<String>>();

          await tester.sendKey(LogicalKey.space);
          await tester.sendArrowRight();
          await tester.sendKey(LogicalKey.space);
          await tester.sendEnter();
          expect(tester.terminalState.containsText('Move 2 items to'), isTrue);
          await tester.sendArrowDown();
          await tester.sendArrowDown();
          await tester.sendEnter();

          expect(state.values, {
            'Inbox': ['beta'],
            'Doing': <String>[],
            'Done': ['alpha', 'gamma'],
          });
        });
      },
    );

    test(
      'answer lists use flattened configured order rather than arrival order',
      () async {
        await testNocterm(
          'transfer configured order',
          size: const Size(80, 24),
          (tester) async {
            await tester.pumpComponent(
              TransferField<String>(label: 'work', lists: transferTestLists()),
            );
            final state = tester.findState<TransferFieldState<String>>();

            Future<void> moveHighlightedToDone() async {
              await tester.sendEnter();
              await tester.sendArrowDown();
              await tester.sendEnter();
            }

            await tester.sendArrowDown();
            await moveHighlightedToDone();
            await moveHighlightedToDone();

            expect(state.values?['Done'], ['alpha', 'beta']);
          },
        );
      },
    );

    test(
      'Ctrl+U clears the answer and restores configured membership',
      () async {
        await testNocterm('transfer reset', size: const Size(80, 24), (
          tester,
        ) async {
          await tester.pumpComponent(
            TransferField<String>(label: 'work', lists: transferTestLists()),
          );
          final state = tester.findState<TransferFieldState<String>>();
          final initialX = tester.terminalState.findText('Alpha').first.x;

          await tester.sendEnter();
          await tester.sendEnter();
          expect(state.values, isNotNull);
          expect(
            tester.terminalState.findText('Alpha').first.x,
            greaterThan(initialX),
          );

          await sendCtrlU(tester);
          expect(state.values, isNull);
          expect(tester.terminalState.findText('Alpha').first.x, initialX);
        });
      },
    );

    test('maxSelections is a uniform per-list capacity', () async {
      await testNocterm('transfer capacity', size: const Size(80, 24), (
        tester,
      ) async {
        await tester.pumpComponent(
          TransferField<String>(
            label: 'work',
            maxSelections: 1,
            lists: {
              'Inbox': [const TransferOption(value: 'alpha', label: 'Alpha')],
              'Holding': [const TransferOption(value: 'beta', label: 'Beta')],
              'Doing': const [],
            },
          ),
        );
        final state = tester.findState<TransferFieldState<String>>();

        await tester.sendEnter();
        await tester.sendArrowDown();
        await tester.sendEnter();
        expect(state.values?['Doing'], ['alpha']);

        await tester.sendArrowRight();
        await tester.sendEnter();
        await tester.sendArrowDown();
        await tester.sendArrowDown();
        await tester.sendEnter();
        expect(
          tester.terminalState.containsText('At most 1 item in each list.'),
          isTrue,
        );
        expect(state.values?['Doing'], ['alpha']);
        expect(state.values?['Holding'], ['beta']);
      });
    });

    test(
      'locked rows can be highlighted but not transferred or marked',
      () async {
        await testNocterm('transfer locked row', size: const Size(80, 24), (
          tester,
        ) async {
          await tester.pumpComponent(
            TransferField<String>(
              label: 'work',
              lists: {
                'Inbox': [
                  const TransferOption(
                    value: 'locked',
                    label: 'Locked',
                    transferable: false,
                  ),
                ],
                'Done': const [],
              },
            ),
          );
          final state = tester.findState<TransferFieldState<String>>();

          await tester.sendKey(LogicalKey.space);
          expect(
            tester.terminalState.containsText(
              'This option cannot be transferred.',
            ),
            isTrue,
          );
          await tester.sendEnter();
          expect(state.values, isNull);
        });
      },
    );

    test('strict construction rejects invalid partitions and capacities', () {
      expect(
        () => TransferField<String>(label: 'bad', lists: const {}),
        throwsArgumentError,
      );
      expect(
        () => TransferField<String>(label: 'bad', lists: {' ': const []}),
        throwsArgumentError,
      );
      expect(
        () => TransferField<String>(
          label: 'bad',
          lists: {
            'One': [const TransferOption(value: 'a', label: 'A')],
            'Two': [const TransferOption(value: 'a', label: 'A again')],
          },
        ),
        throwsArgumentError,
      );
      expect(
        () => TransferField<String>(
          label: 'bad',
          maxSelections: 1,
          lists: {
            'One': [
              const TransferOption(value: 'a', label: 'A'),
              const TransferOption(value: 'b', label: 'B'),
            ],
          },
        ),
        throwsArgumentError,
      );
    });
  });

  group('presentation and navigation', () {
    test('narrow widths page hidden list columns into view', () async {
      await testNocterm('transfer column paging', size: const Size(80, 24), (
        tester,
      ) async {
        await tester.pumpComponent(
          TransferField<String>(
            label: 'work',
            lists: {
              for (var i = 1; i <= 5; i++)
                'Lane $i': [TransferOption(value: 'item-$i', label: 'Item $i')],
            },
          ),
        );

        expect(tester.terminalState.containsText('Lists 1-3 of 5'), isTrue);
        await tester.sendArrowRight();
        await tester.sendArrowRight();
        await tester.sendArrowRight();
        expect(tester.terminalState.containsText('Lists 2-4 of 5'), isTrue);
        await tester.sendArrowRight();
        expect(tester.terminalState.containsText('Lists 3-5 of 5'), isTrue);
        await tester.sendArrowRight();
        expect(tester.terminalState.containsText('Lists 1-3 of 5'), isTrue);
      });
    });

    test('list rows are bounded and keyboard movement scrolls them', () async {
      await testNocterm('transfer row scrolling', size: const Size(80, 24), (
        tester,
      ) async {
        await tester.pumpComponent(
          TransferField<String>(
            label: 'work',
            lists: {
              'Inbox': [
                for (var i = 1; i <= 8; i++)
                  TransferOption(value: 'item-$i', label: 'Item $i'),
              ],
              'Done': const [],
            },
          ),
        );

        expect(tester.terminalState.containsText('Item 6'), isFalse);
        await tester.sendKey(LogicalKey.end);
        expect(tester.terminalState.containsText('Item 8'), isTrue);
        expect(tester.terminalState.containsText('Item 1'), isFalse);
      });
    });

    test(
      'single click highlights and double click opens the target picker',
      () async {
        await testNocterm('transfer mouse rows', size: const Size(80, 24), (
          tester,
        ) async {
          await tester.pumpComponent(
            TransferField<String>(label: 'work', lists: transferTestLists()),
          );
          final state = tester.findState<TransferFieldState<String>>();
          final beta = tester.terminalState.findText('Beta').first;

          await tester.tap(beta.x, beta.y);
          await tester.tap(beta.x, beta.y);
          expect(tester.terminalState.containsText('Move 1 item to'), isTrue);
          await tester.sendEnter();
          expect(state.values?['Doing'], contains('beta'));
        });
      },
    );

    test(
      'dragging an unmarked row shows no batch ghost and drops it visibly',
      () async {
        await testNocterm('transfer single drag', size: const Size(80, 24), (
          tester,
        ) async {
          await tester.pumpComponent(
            TransferField<String>(label: 'work', lists: transferTestLists()),
          );
          final state = tester.findState<TransferFieldState<String>>();
          final alpha = tester.terminalState.findText('Alpha').first;
          final done = tester.terminalState.findText('(empty)').first;

          await tester.mouseMove(alpha.x, alpha.y, done.x, done.y);
          expect(state.values?['Done'], ['alpha']);
        });
      },
    );

    test(
      'dragging a marked row carries the batch and shows a following ghost',
      () async {
        await testNocterm('transfer batch ghost', size: const Size(80, 24), (
          tester,
        ) async {
          await tester.pumpComponent(
            TransferField<String>(label: 'work', lists: transferTestLists()),
          );
          final state = tester.findState<TransferFieldState<String>>();
          await tester.sendKey(LogicalKey.keyA);
          final alpha = tester.terminalState.findText('Alpha').first;
          final ghostX = alpha.x + 10;
          final ghostY = alpha.y;

          await tester.press(alpha.x, alpha.y);
          await tester.sendMouseEvent(
            MouseEvent(
              button: MouseButton.left,
              x: ghostX,
              y: ghostY,
              pressed: true,
              isMotion: true,
            ),
          );
          final ghost = tester.terminalState.findText('2 items').first;
          expect(ghost.x, ghostX + 1);
          expect(ghost.y, ghostY);

          final done = tester.terminalState.findText('(empty)').first;
          await tester.sendMouseEvent(
            MouseEvent(
              button: MouseButton.left,
              x: done.x,
              y: done.y,
              pressed: true,
              isMotion: true,
            ),
          );
          await tester.release(done.x, done.y);
          expect(state.values?['Done'], ['alpha', 'beta']);
        });
      },
    );

    test('dragging a locked row does not transfer it', () async {
      await testNocterm('transfer locked drag', size: const Size(80, 24), (
        tester,
      ) async {
        await tester.pumpComponent(
          TransferField<String>(
            label: 'work',
            lists: {
              'Inbox': [
                const TransferOption(
                  value: 'locked',
                  label: 'Locked',
                  transferable: false,
                ),
              ],
              'Done': const [],
            },
          ),
        );
        final state = tester.findState<TransferFieldState<String>>();
        final locked = tester.terminalState.findText('Locked').first;
        final done = tester.terminalState.findText('(empty)').first;
        await tester.mouseMove(locked.x, locked.y, done.x, done.y);
        expect(state.values, isNull);
      });
    });

    test('mouse wheel scrolls the hovered list', () async {
      await testNocterm('transfer mouse wheel', size: const Size(80, 24), (
        tester,
      ) async {
        await tester.pumpComponent(
          TransferField<String>(
            label: 'work',
            lists: {
              'Inbox': [
                for (var i = 1; i <= 8; i++)
                  TransferOption(value: 'item-$i', label: 'Item $i'),
              ],
              'Done': const [],
            },
          ),
        );
        expect(tester.terminalState.containsText('Item 6'), isFalse);
        await tester.sendMouseEvent(
          const MouseEvent(
            button: MouseButton.wheelDown,
            x: 10,
            y: 4,
            pressed: true,
          ),
        );
        expect(tester.terminalState.containsText('Item 6'), isTrue);
      });
    });
  });

  group('form integration', () {
    test('a single form emits the complete partition map', () async {
      await testNocterm('transfer form emission', size: const Size(80, 24), (
        tester,
      ) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (values) {
              submitted = values;
              return null;
            },
            children: [
              TransferField<String>(label: 'work', lists: transferTestLists()),
            ],
          ),
        );

        await tester.sendEnter();
        await tester.sendEnter();
        await tester.sendTab();
        await tester.sendEnter();

        expect(submitted, {
          'work': {
            'Inbox': ['beta'],
            'Doing': ['alpha', 'gamma'],
            'Done': <String>[],
          },
        });
      });
    });

    test(
      'strict ASCII chrome frames transfer lists without Unicode borders',
      () async {
        await testNocterm('transfer ascii frame', size: const Size(80, 24), (
          tester,
        ) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: TransferField<String>(
                label: 'work',
                lists: transferTestLists(),
              ),
            ),
          );
          expect(tester.terminalState.containsText('+'), isTrue);
          expect(tester.terminalState.containsText('|'), isTrue);
          expect(tester.terminalState.containsText('┌'), isFalse);
        });
      },
    );

    test('generated help includes multi-list transfer editing keys', () async {
      await testNocterm('transfer generated help', size: const Size(80, 24), (
        tester,
      ) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: [
              TransferField<String>(label: 'work', lists: transferTestLists()),
            ],
          ),
        );
        await tester.sendKey(LogicalKey.f1);
        // With no marks, Space and Enter (destination picker) lead the keys.
        expect(
          tester.terminalState.containsText(
            'Choose a destination for the batch or row',
          ),
          isTrue,
        );
        expect(
          tester.terminalState.containsText('Clear the global batch'),
          isFalse,
        );
        // Marking options makes the batch keys appear first.
        await tester.sendKey(LogicalKey.escape);
        await tester.sendKey(LogicalKey.space);
        await tester.sendKey(LogicalKey.f1);
        expect(
          tester.terminalState.containsText('Clear the global batch'),
          isTrue,
        );
      });
    });
  });

  group('modal editing', () {
    test(
      'standalone modal mounting fails with a clear configuration error',
      () async {
        await testNocterm('standalone transfer modal', (tester) async {
          Object? error;
          try {
            await tester.pumpComponent(
              TransferField<String>.modal(
                label: 'work',
                lists: transferTestLists(),
              ),
            );
          } catch (e) {
            error = e;
          }
          expect(error, isA<StateError>());
          expect(
            error.toString(),
            contains('form-owned modal editing surface'),
          );
        });
      },
    );

    test('Escape discards draft work and Done commits it', () async {
      await testNocterm('transfer modal draft', size: const Size(80, 24), (
        tester,
      ) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: [
              TransferField<String>.modal(
                label: 'work',
                lists: transferTestLists(),
              ),
            ],
          ),
        );
        final state = tester.findState<TransferFieldState<String>>();

        await tester.sendEnter();
        await tester.sendEnter();
        await tester.sendEnter();
        await tester.sendKey(LogicalKey.escape);
        expect(state.values, isNull);

        await tester.sendEnter();
        await tester.sendEnter();
        await tester.sendEnter();
        await tester.sendKey(LogicalKey.keyD);
        expect(state.values?['Doing'], ['alpha', 'gamma']);
      });
    });

    test(
      'picker Escape cancels targeting before modal Escape closes the draft',
      () async {
        await testNocterm(
          'transfer modal picker escape',
          size: const Size(80, 24),
          (tester) async {
            await tester.pumpComponent(
              SingleForm(
                onSuccess: (_) => null,
                children: [
                  TransferField<String>.modal(
                    label: 'work',
                    lists: transferTestLists(),
                  ),
                ],
              ),
            );
            await tester.sendEnter();
            await tester.sendEnter();
            expect(tester.terminalState.containsText('Move 1 item to'), isTrue);
            await tester.sendKey(LogicalKey.escape);
            expect(
              tester.terminalState.containsText('Move 1 item to'),
              isFalse,
            );
            expect(tester.terminalState.containsText('[ Done ]'), isTrue);
            await tester.sendKey(LogicalKey.escape);
            expect(tester.terminalState.containsText('[ Done ]'), isFalse);
          },
        );
      },
    );

    test('dragging inside the modal edits only the draft until Done', () async {
      await testNocterm('transfer modal drag', size: const Size(80, 24), (
        tester,
      ) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: [
              TransferField<String>.modal(
                label: 'work',
                lists: transferTestLists(),
              ),
            ],
          ),
        );
        final state = tester.findState<TransferFieldState<String>>();
        await tester.sendEnter();
        final alpha = tester.terminalState.findText('Alpha').first;
        final done = tester.terminalState.findText('(empty)').first;
        await tester.mouseMove(alpha.x, alpha.y, done.x, done.y);
        expect(state.values, isNull);
        await tester.sendKey(LogicalKey.keyD);
        expect(state.values?['Done'], ['alpha']);
      });
    });

    test('the form-owned surface blocks underlying input and coordinates with help', () async {
      await testNocterm(
        'transfer modal shell coordination',
        size: const Size(80, 24),
        (tester) async {
          var submitted = false;
          await tester.pumpComponent(
            SingleForm(
              onSuccess: (_) {
                submitted = true;
                return null;
              },
              children: [
                TransferField<String>.modal(
                  label: 'work',
                  lists: transferTestLists(),
                ),
              ],
            ),
          );
          expect(tester.terminalState.containsText('[ Submit ]'), isTrue);
          final submit = tester.terminalState.findText('Submit').first;
          await tester.sendEnter();
          expect(tester.terminalState.containsText('[ Submit ]'), isFalse);
          await tester.tap(submit.x, submit.y);
          expect(submitted, isFalse);

          await sendCtrlX(tester);
          expect(tester.terminalState.containsText('NAV MODE'), isFalse);
          await tester.sendKey(LogicalKey.f1);
          expect(tester.terminalState.containsText('Form help'), isTrue);
          await tester.sendKey(LogicalKey.escape);
          expect(tester.terminalState.containsText('Form help'), isFalse);
          await tester.sendKey(LogicalKey.escape);
          expect(tester.terminalState.containsText('[ Submit ]'), isTrue);
        },
      );
    });
  });
}
