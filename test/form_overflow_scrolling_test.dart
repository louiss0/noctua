import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

import 'test_fields.dart';

KeyboardEvent _ctrlX() => const KeyboardEvent(
  logicalKey: LogicalKey.keyX,
  modifiers: ModifierKeys(ctrl: true),
);

void main() {
  test('an overflowing single form clips its body, shows a persistent scrollbar, and pins shell submit', () async {
    await testNocterm('overflowing single form', size: const Size(60, 10), (
      tester,
    ) async {
      await tester.pumpComponent(
        SingleForm(
          onSuccess: (_) => null,
          children: const [
            TestTextField(label: 'first'),
            TestTextField(label: 'second'),
            TestTextField(label: 'third'),
            TestTextField(label: 'fourth'),
            TestTextField(label: 'fifth'),
          ],
        ),
      );

      final submit = tester.terminalState.findText('[ Submit ]');
      expect(submit.length, 1);
      expect(submit.single.y, greaterThanOrEqualTo(7));
      expect(tester.terminalState.containsText('fifth'), isFalse);
      expect(tester.terminalState.containsText('▲'), isTrue);
      expect(tester.terminalState.containsText('▼'), isTrue);
    });
  });

  test(
    'an overflowing rotating form uses the shared scrollable body region',
    () async {
      await testNocterm('overflowing rotating form', size: const Size(60, 11), (
        tester,
      ) async {
        await tester.pumpComponent(
          RotatingForm(
            onSuccess: (_) => null,
            fieldSets: const [
              FieldSet(
                name: 'Account',
                children: [
                  TestTextField(label: 'first'),
                  TestTextField(label: 'second'),
                  TestTextField(label: 'third'),
                  TestTextField(label: 'fourth'),
                  TestTextField(label: 'fifth'),
                ],
              ),
              FieldSet(
                name: 'Contact',
                children: [TestTextField(label: 'email')],
              ),
            ],
          ),
        );

        final submit = tester.terminalState.findText('[ Submit ]');
        expect(submit.length, 1);
        expect(submit.single.y, greaterThanOrEqualTo(7));
        expect(tester.terminalState.containsText('fifth'), isFalse);
        expect(tester.terminalState.containsText('▲'), isTrue);
        expect(tester.terminalState.containsText('▼'), isTrue);
      });
    },
  );

  test(
    'focus-following scroll reveals focused fields with minimal movement',
    () async {
      await testNocterm('focus follows overflow', size: const Size(60, 10), (
        tester,
      ) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: const [
              TestTextField(label: 'first'),
              TestTextField(label: 'second'),
              TestTextField(label: 'third'),
              TestTextField(label: 'fourth'),
              TestTextField(label: 'fifth'),
            ],
          ),
        );

        expect(tester.terminalState.containsText('> first'), isTrue);
        expect(tester.terminalState.containsText('> second'), isFalse);

        await tester.sendTab();

        expect(tester.terminalState.containsText('> second'), isTrue);
        expect(tester.terminalState.containsText('[ Submit ]'), isTrue);

        for (var i = 0; i < 3; i++) {
          await tester.sendTab();
        }
        expect(tester.terminalState.containsText('> fifth'), isTrue);

        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.tab,
            modifiers: ModifierKeys(shift: true),
          ),
        );
        expect(tester.terminalState.containsText('> fourth'), isTrue);
      });
    },
  );

  test(
    'navigation-mode page and boundary keys scroll without moving focus',
    () async {
      await testNocterm('navigation scroll keys', size: const Size(60, 10), (
        tester,
      ) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: const [
              TestTextField(label: 'first'),
              TestTextField(label: 'second'),
              TestTextField(label: 'third'),
              TestTextField(label: 'fourth'),
              TestTextField(label: 'fifth'),
            ],
          ),
        );

        await tester.sendKeyEvent(_ctrlX());
        await tester.sendKey(LogicalKey.pageDown);
        expect(tester.terminalState.containsText('first'), isFalse);
        expect(tester.terminalState.containsText('third'), isTrue);

        await tester.sendKey(LogicalKey.pageUp);
        expect(tester.terminalState.containsText('first'), isTrue);

        await tester.sendKey(LogicalKey.end);
        expect(tester.terminalState.containsText('fifth'), isTrue);

        await tester.sendKey(LogicalKey.home);
        expect(tester.terminalState.containsText('first'), isTrue);
      });
    },
  );

  test('mouse-wheel input scrolls an overflowing body', () async {
    await testNocterm('mouse wheel overflow', size: const Size(60, 10), (
      tester,
    ) async {
      await tester.pumpComponent(
        SingleForm(
          onSuccess: (_) => null,
          children: const [
            TestTextField(label: 'first'),
            TestTextField(label: 'second'),
            TestTextField(label: 'third'),
            TestTextField(label: 'fourth'),
            TestTextField(label: 'fifth'),
          ],
        ),
      );

      for (var i = 0; i < 2; i++) {
        await tester.sendMouseEvent(
          const MouseEvent(
            button: MouseButton.wheelDown,
            x: 30,
            y: 4,
            pressed: true,
          ),
        );
      }

      expect(tester.terminalState.containsText('first'), isFalse);
      expect(tester.terminalState.containsText('third'), isTrue);
      expect(tester.terminalState.containsText('[ Submit ]'), isTrue);
    });
  });

  test('host resize keeps the focused participant visible', () async {
    await testNocterm('resize focus visibility', size: const Size(60, 24), (
      tester,
    ) async {
      await tester.pumpComponent(
        const _ResizableHost(
          initialHeight: 10,
          child: SingleForm(
            onSuccess: _noopSubmit,
            children: [
              TestTextField(label: 'first'),
              TestTextField(label: 'second'),
              TestTextField(label: 'third'),
              TestTextField(label: 'fourth'),
              TestTextField(label: 'fifth'),
            ],
          ),
        ),
      );
      await tester.sendTab();
      expect(tester.terminalState.containsText('> second'), isTrue);

      tester.findState<_ResizableHostState>().resize(7);
      await tester.pump();

      expect(tester.terminalState.containsText('> second'), isTrue);
    });
  });

  test(
    'a rotating form resets vertical scroll after a committed switch',
    () async {
      await testNocterm('rotating scroll reset', size: const Size(60, 10), (
        tester,
      ) async {
        await tester.pumpComponent(
          RotatingForm(
            onSuccess: (_) => null,
            fieldSets: [
              FieldSet(name: 'Alpha', children: _overflowFields('a')),
              FieldSet(name: 'Beta', children: _overflowFields('b')),
            ],
          ),
        );

        await tester.sendKeyEvent(_ctrlX());
        await tester.sendKey(LogicalKey.end);
        expect(tester.terminalState.containsText('a-1'), isFalse);
        expect(tester.terminalState.containsText('a-5'), isTrue);

        final beta = tester.terminalState.findText('[ Beta ]').single;
        await tester.tap(beta.x + 2, beta.y);
        await tester.pump();

        expect(tester.terminalState.containsText('> b-1'), isTrue);
        expect(tester.terminalState.containsText('b-5'), isFalse);
      });
    },
  );

  test(
    'ownsSubmitAction keeps a custom submit action inside scrollable content',
    () async {
      await testNocterm('owned submit overflow', size: const Size(60, 10), (
        tester,
      ) async {
        await tester.pumpComponent(
          RotatingForm(
            onSuccess: (_) => null,
            fieldSets: [
              FieldSet(
                name: 'Custom',
                ownsSubmitAction: true,
                children: [
                  ..._overflowFields('owned'),
                  const FormSubmitAction(label: 'Custom send'),
                ],
              ),
            ],
          ),
        );

        expect(tester.terminalState.containsText('Custom send'), isFalse);
        expect(tester.terminalState.containsText('▲'), isTrue);

        for (var i = 0; i < 5; i++) {
          await tester.sendTab();
        }

        expect(tester.terminalState.containsText('Custom send'), isTrue);
      });
    },
  );

  test(
    'rotating structural themes keep shell submit available during overflow',
    () async {
      for (final theme in RotatingFormStructureTheme.values) {
        await testNocterm(
          'rotating overflow structure ${theme.name}',
          size: const Size(60, 16),
          (tester) async {
            await tester.pumpComponent(
              RotatingForm(
                structureTheme: theme,
                onSuccess: (_) => null,
                fieldSets: [
                  FieldSet(name: 'Alpha', children: _overflowFields('field')),
                ],
              ),
            );

            expect(
              tester.terminalState.findText('[ Submit ]'),
              hasLength(1),
              reason: theme.name,
            );
            expect(
              tester.terminalState.containsText('▲'),
              isTrue,
              reason: theme.name,
            );
          },
        );
      }
    },
  );

  test('overflowing rotating field sets retain width, layout, theme, structure, and submit-label overrides', () async {
    await testNocterm('rotating overflow overrides', size: const Size(60, 16), (
      tester,
    ) async {
      await tester.pumpComponent(
        RotatingForm(
          onSuccess: (_) => null,
          fieldSets: [
            FieldSet(name: 'Plain', children: _overflowFields('plain')),
            FieldSet(
              name: 'Themed',
              width: RotatingFormWidth.compact,
              structureTheme: RotatingFormStructureTheme.cardShell,
              submitLabel: 'Finish',
              layout: const FormLayout(spacing: null),
              theme: TuiThemeData.dark.copyWith(
                primary: const Color(0x00112233),
              ),
              children: _overflowFields('themed'),
            ),
          ],
        ),
      );

      final themed = tester.terminalState.findText('[ Themed ]').single;
      await tester.tap(themed.x + 2, themed.y);
      await tester.pump();

      expect(tester.terminalState.containsText('> themed-1'), isTrue);
      expect(tester.terminalState.findText('[ Finish ]'), hasLength(1));
      expect(tester.terminalState.containsText('╭'), isTrue);
      final first = tester.terminalState.findText('themed-1').single;
      final second = tester.terminalState.findText('themed-2').single;
      expect(first.x, greaterThan(8));
      expect(second.y - first.y, 3);
      expect(
        tester.terminalState.getCellAt(first.x, first.y)?.style.color,
        const Color(0x00112233),
      );
    });
  });

  test('a fitting form keeps centering, vertical alignment, and overflow-free chrome', () async {
    await testNocterm('fitting form layout', size: const Size(60, 24), (
      tester,
    ) async {
      await tester.pumpComponent(
        const SingleForm(
          width: SingleFormWidth.compact,
          layout: FormLayout(verticalAlignment: MainAxisAlignment.center),
          onSuccess: _noopSubmit,
          children: [
            TestTextField(label: 'first'),
            TestTextField(label: 'second'),
          ],
        ),
      );

      final first = tester.terminalState.findText('> first').single;
      expect(first.x, greaterThan(8));
      expect(first.y, greaterThan(5));
      expect(tester.terminalState.findText('[ Submit ]'), hasLength(1));
      expect(tester.terminalState.containsText('▲'), isFalse);
      expect(tester.terminalState.containsText('▼'), isFalse);
    });
  });

  test(
    'single-form structural themes keep shell submit available during overflow',
    () async {
      for (final theme in SingleFormStructureTheme.values) {
        await testNocterm(
          'overflow structure ${theme.name}',
          size: const Size(60, 14),
          (tester) async {
            await tester.pumpComponent(
              SingleForm(
                structureTheme: theme,
                onSuccess: (_) => null,
                children: _overflowFields('field'),
              ),
            );

            final submit = tester.terminalState.findText('[ Submit ]');
            expect(submit, hasLength(1), reason: theme.name);
            expect(
              submit.single.y,
              greaterThanOrEqualTo(5),
              reason: theme.name,
            );
            expect(
              tester.terminalState.containsText('▲'),
              isTrue,
              reason: theme.name,
            );
            expect(
              tester.terminalState.containsText('▼'),
              isTrue,
              reason: theme.name,
            );
          },
        );
      }
    },
  );

  test(
    'scrollbar glyphs contrast with surface-filled structural chrome',
    () async {
      await testNocterm('scrollbar contrast', size: const Size(60, 16), (
        tester,
      ) async {
        await tester.pumpComponent(
          SingleForm(
            structureTheme: SingleFormStructureTheme.cardShell,
            onSuccess: (_) => null,
            children: _overflowFields('contrast'),
          ),
        );

        final scrollbarX = tester.terminalState.findText('▼').single.x;
        final trackCells = <Cell>[];
        for (var y = 0; y < tester.terminalState.size.height; y++) {
          final cell = tester.terminalState.getCellAt(scrollbarX, y);
          if (cell != null && cell.char == '│') {
            trackCells.add(cell);
          }
        }

        expect(trackCells.length, greaterThan(0));
        for (final cell in trackCells) {
          expect(cell.style.color, isNot(cell.style.backgroundColor));
        }
      });
    },
  );

  test('ASCII shell treatment uses printable ASCII scrollbar glyphs', () async {
    await testNocterm('ascii overflow scrollbar', size: const Size(60, 10), (
      tester,
    ) async {
      await tester.pumpComponent(
        AsciiThemeScope(
          profile: AsciiThemePresets.classicPlus,
          child: SingleForm(
            onSuccess: (_) => null,
            children: _overflowFields('ascii'),
          ),
        ),
      );

      expect(tester.terminalState.containsText('^'), isTrue);
      expect(tester.terminalState.containsText('v'), isTrue);
      expect(tester.terminalState.containsText('▲'), isFalse);
      expect(tester.terminalState.containsText('▼'), isFalse);
      expect(tester.terminalState.containsText('│'), isFalse);
    });
  });

  test(
    'editing-mode page keys are inert while navigation arrows move focus',
    () async {
      await testNocterm('navigation key ownership', size: const Size(60, 10), (
        tester,
      ) async {
        await tester.pumpComponent(
          SingleForm(onSuccess: (_) => null, children: _overflowFields('key')),
        );

        await tester.sendKey(LogicalKey.pageDown);
        expect(tester.terminalState.containsText('key-1'), isTrue);
        expect(tester.terminalState.containsText('key-4'), isFalse);

        await tester.sendKeyEvent(_ctrlX());
        await tester.sendKey(LogicalKey.arrowDown);
        expect(tester.terminalState.containsText('> key-2'), isTrue);
      });
    },
  );

  test(
    'dynamic content-height changes keep the focused participant visible',
    () async {
      await testNocterm('dynamic focus visibility', size: const Size(60, 10), (
        tester,
      ) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: [
              const _DynamicHeightNote(),
              ..._overflowFields('dynamic'),
            ],
          ),
        );

        for (var i = 0; i < 4; i++) {
          await tester.sendTab();
        }
        expect(tester.terminalState.containsText('> dynamic-5'), isTrue);

        tester.findState<_DynamicHeightNoteState>().setRows(6);
        await tester.pump();

        expect(tester.terminalState.containsText('> dynamic-5'), isTrue);
      });
    },
  );

  test('content becoming shorter clamps the scrollable body region', () async {
    await testNocterm('shortening clamp', size: const Size(60, 10), (
      tester,
    ) async {
      await tester.pumpComponent(
        const SingleForm(
          onSuccess: _noopSubmit,
          children: [
            _DynamicHeightNote(initialRows: 8),
            Text('tail one'),
            Text('tail two'),
            Text('tail three'),
            Text('tail four'),
            Text('tail five'),
          ],
        ),
      );

      await tester.sendKeyEvent(_ctrlX());
      await tester.sendKey(LogicalKey.end);
      expect(tester.terminalState.containsText('tail five'), isTrue);

      tester.findState<_DynamicHeightNoteState>().setRows(0);
      await tester.pump();

      expect(tester.terminalState.containsText('tail five'), isTrue);
      expect(tester.terminalState.containsText('▲'), isTrue);
    });
  });

  test(
    'an extremely short terminal preserves a body row before pinned submit',
    () async {
      await testNocterm('short terminal overflow', size: const Size(60, 4), (
        tester,
      ) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: _overflowFields('short'),
          ),
        );

        expect(tester.terminalState.containsText('> short-1'), isTrue);
        expect(tester.terminalState.containsText('[ Submit ]'), isFalse);
      });
    },
  );

  test('nested vertical flex overflow is not misreported as unsupported direct flex', () async {
    final reported = <Object>[];
    final previousHandler = NoctermError.onError;
    NoctermError.onError = (details) => reported.add(details.exception);
    try {
      await testNocterm('nested flex overflow', size: const Size(60, 24), (
        tester,
      ) async {
        await tester.pumpComponent(
          const SingleForm(
            onSuccess: _noopSubmit,
            children: [
              _NestedOverflowingColumn(),
              TestTextField(label: 'fits'),
              Spacer(),
            ],
          ),
        );
        await tester.pump();

        expect(tester.terminalState.containsText('> fits'), isTrue);
      });
    } finally {
      NoctermError.onError = previousHandler;
    }

    expect(
      reported.whereType<StateError>().where(
        (error) => error.message.contains('Direct vertical flex children'),
      ),
      hasLength(0),
      reason: 'frame errors: $reported',
    );
  });

  test('unsupported overflowing vertical flex fails clearly', () async {
    final reported = <Object>[];
    final previousHandler = NoctermError.onError;
    NoctermError.onError = (details) => reported.add(details.exception);
    try {
      await testNocterm('overflowing flex failure', size: const Size(60, 10), (
        tester,
      ) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: [..._overflowFields('flex'), const Spacer()],
          ),
        );
        await tester.pump();
      });
    } finally {
      NoctermError.onError = previousHandler;
    }

    expect(
      reported.any(
        (error) =>
            error is StateError &&
            error.message.contains('Direct vertical flex children'),
      ),
      isTrue,
      reason: 'frame errors: $reported',
    );
  });

  test('unsupported overflowing expanded flex fails clearly', () async {
    final reported = <Object>[];
    final previousHandler = NoctermError.onError;
    NoctermError.onError = (details) => reported.add(details.exception);
    try {
      await testNocterm(
        'overflowing expanded failure',
        size: const Size(60, 10),
        (tester) async {
          await tester.pumpComponent(
            SingleForm(
              onSuccess: (_) => null,
              children: [
                ..._overflowFields('expanded'),
                Expanded(child: const SizedBox()),
              ],
            ),
          );
          await tester.pump();
        },
      );
    } finally {
      NoctermError.onError = previousHandler;
    }

    expect(
      reported.any(
        (error) =>
            error is StateError &&
            error.message.contains('Direct vertical flex children'),
      ),
      isTrue,
      reason: 'frame errors: $reported',
    );
  });

  test('unsupported overflowing vertical flex fails clearly in a paginated field set', () async {
    final reported = <Object>[];
    final previousHandler = NoctermError.onError;
    NoctermError.onError = (details) => reported.add(details.exception);
    try {
      await testNocterm(
        'paginated overflowing flex failure',
        size: const Size(60, 10),
        (tester) async {
          await tester.pumpComponent(
            PaginatedForm(
              onSuccess: (_) => null,
              fieldSets: [
                FieldSet(
                  name: 'Page',
                  children: [..._overflowFields('flex'), const Spacer()],
                ),
              ],
            ),
          );
          await tester.pump();
        },
      );
    } finally {
      NoctermError.onError = previousHandler;
    }

    expect(
      reported.any(
        (error) =>
            error is StateError &&
            error.message.contains('Direct vertical flex children'),
      ),
      isTrue,
      reason: 'frame errors: $reported',
    );
  });

  test('an overflowing paginated form clips its body and shows a persistent scrollbar', () async {
    await testNocterm(
      'paginated overflow scrolling',
      size: const Size(60, 10),
      (tester) async {
        await tester.pumpComponent(
          PaginatedForm(
            onSuccess: (_) => null,
            fieldSets: [
              FieldSet(name: 'Page', children: _overflowFields('page')),
              const FieldSet(
                name: 'Finish',
                children: [TestTextField(label: 'finish')],
              ),
            ],
          ),
        );

        expect(tester.terminalState.containsText('page-5'), isFalse);
        expect(tester.terminalState.containsText('▲'), isTrue);
        expect(tester.terminalState.containsText('▼'), isTrue);
        expect(tester.terminalState.findText('[ Next > ]'), hasLength(1));
      },
    );
  });

  test(
    'focus-following scroll reveals focused fields in a paginated form',
    () async {
      await testNocterm(
        'paginated focus follows overflow',
        size: const Size(60, 10),
        (tester) async {
          await tester.pumpComponent(
            PaginatedForm(
              onSuccess: (_) => null,
              fieldSets: [
                FieldSet(name: 'Page', children: _overflowFields('page')),
                const FieldSet(
                  name: 'Finish',
                  children: [TestTextField(label: 'finish')],
                ),
              ],
            ),
          );

          expect(tester.terminalState.containsText('> page-1'), isTrue);
          expect(tester.terminalState.containsText('page-5'), isFalse);

          for (var i = 0; i < 4; i++) {
            await tester.sendTab();
          }

          expect(tester.terminalState.containsText('> page-5'), isTrue);
          expect(tester.terminalState.findText('[ Next > ]'), hasLength(1));
        },
      );
    },
  );

  test(
    'navigation-mode page and boundary keys scroll a paginated field set',
    () async {
      await testNocterm(
        'paginated navigation scroll keys',
        size: const Size(60, 10),
        (tester) async {
          await tester.pumpComponent(
            PaginatedForm(
              onSuccess: (_) => null,
              fieldSets: [
                FieldSet(name: 'Page', children: _overflowFields('page')),
                const FieldSet(
                  name: 'Finish',
                  children: [TestTextField(label: 'finish')],
                ),
              ],
            ),
          );

          await tester.sendKeyEvent(_ctrlX());
          await tester.sendKey(LogicalKey.end);
          expect(tester.terminalState.containsText('page-1'), isFalse);
          expect(tester.terminalState.containsText('page-5'), isTrue);

          await tester.sendKey(LogicalKey.home);
          expect(tester.terminalState.containsText('page-1'), isTrue);

          await tester.sendKey(LogicalKey.pageDown);
          expect(tester.terminalState.containsText('page-1'), isFalse);

          await tester.sendKey(LogicalKey.pageUp);
          expect(tester.terminalState.containsText('page-1'), isTrue);
        },
      );
    },
  );

  test('paginated structural themes use the scrollable body region during overflow', () async {
    for (final theme in PaginatedFormStructureTheme.values) {
      await testNocterm(
        'paginated overflow structure ${theme.name}',
        size: const Size(70, 14),
        (tester) async {
          await tester.pumpComponent(
            PaginatedForm(
              structureTheme: theme,
              onSuccess: (_) => null,
              fieldSets: [
                FieldSet(name: 'Page', children: _overflowFields('page')),
                const FieldSet(
                  name: 'Finish',
                  children: [TestTextField(label: 'finish')],
                ),
              ],
            ),
          );

          expect(
            tester.terminalState.containsText('▲'),
            isTrue,
            reason: theme.name,
          );
          expect(
            tester.terminalState.containsText('▼'),
            isTrue,
            reason: theme.name,
          );
          expect(
            tester.terminalState.findText('[ Next > ]'),
            hasLength(1),
            reason: theme.name,
          );
        },
      );
    }
  });

  test(
    'mouse-wheel input scrolls an overflowing paginated field set',
    () async {
      await testNocterm(
        'paginated mouse wheel overflow',
        size: const Size(60, 10),
        (tester) async {
          await tester.pumpComponent(
            PaginatedForm(
              onSuccess: (_) => null,
              fieldSets: [
                FieldSet(name: 'Page', children: _overflowFields('page')),
                const FieldSet(
                  name: 'Finish',
                  children: [TestTextField(label: 'finish')],
                ),
              ],
            ),
          );

          for (var i = 0; i < 2; i++) {
            await tester.sendMouseEvent(
              const MouseEvent(
                button: MouseButton.wheelDown,
                x: 30,
                y: 4,
                pressed: true,
              ),
            );
          }

          expect(tester.terminalState.containsText('page-1'), isFalse);
          expect(tester.terminalState.containsText('page-3'), isTrue);
          expect(tester.terminalState.findText('[ Next > ]'), hasLength(1));
        },
      );
    },
  );

  test(
    'revealing a paginated field switches field sets and scrolls it into view',
    () async {
      final controller = FormController();

      await testNocterm(
        'paginated overflow field reveal',
        size: const Size(60, 10),
        (tester) async {
          await tester.pumpComponent(
            PaginatedForm(
              controller: controller,
              onSuccess: (_) => null,
              fieldSets: [
                const FieldSet(
                  name: 'Start',
                  children: [TestTextField(label: 'start')],
                ),
                FieldSet(name: 'Finish', children: _overflowFields('finish')),
              ],
            ),
          );

          expect(controller.revealField('finish-5'), isTrue);
          await tester.pump();

          expect(tester.terminalState.containsText('Step 2/2: Finish'), isTrue);
          expect(tester.terminalState.containsText('> finish-5'), isTrue);
        },
      );
    },
  );

  test(
    'paginated field state survives scrolling and field set changes',
    () async {
      await testNocterm(
        'paginated overflow state retention',
        size: const Size(60, 10),
        (tester) async {
          await tester.pumpComponent(
            PaginatedForm(
              onSuccess: (_) => null,
              fieldSets: [
                FieldSet(name: 'First', children: _overflowFields('first')),
                FieldSet(name: 'Second', children: _overflowFields('second')),
              ],
            ),
          );

          await tester.enterText('x');
          await tester.sendKeyEvent(_ctrlX());
          await tester.sendKey(LogicalKey.end);
          expect(tester.terminalState.containsText('first-5'), isTrue);
          await tester.sendKeyEvent(_ctrlX());

          for (var i = 0; i < 5; i++) {
            await tester.sendTab();
          }
          await tester.sendEnter();
          expect(tester.terminalState.containsText('Step 2/2: Second'), isTrue);

          await tester.enterText('y');
          for (var i = 0; i < 5; i++) {
            await tester.sendTab();
          }
          await tester.sendEnter();

          expect(tester.terminalState.containsText('Step 1/2: First'), isTrue);
          expect(tester.terminalState.containsText('"x"'), isTrue);

          for (var i = 0; i < 5; i++) {
            await tester.sendTab();
          }
          await tester.sendEnter();
          expect(tester.terminalState.containsText('Step 2/2: Second'), isTrue);
          expect(tester.terminalState.containsText('"y"'), isTrue);
        },
      );
    },
  );

  test('a paginated body-owned submit action remains reachable inside scrollable content', () async {
    Map<String, Object?>? submitted;

    await testNocterm(
      'paginated owned submit overflow',
      size: const Size(60, 10),
      (tester) async {
        await tester.pumpComponent(
          PaginatedForm(
            onSuccess: (values) {
              submitted = values;
              return null;
            },
            fieldSets: [
              const FieldSet(
                name: 'Start',
                children: [TestTextField(label: 'start')],
              ),
              FieldSet(
                name: 'Finish',
                ownsSubmitAction: true,
                children: [
                  ..._overflowFields('finish'),
                  const FormSubmitAction(label: 'Custom send'),
                ],
              ),
            ],
          ),
        );

        await tester.sendTab();
        await tester.sendEnter();
        expect(tester.terminalState.containsText('Step 2/2: Finish'), isTrue);
        expect(tester.terminalState.containsText('Custom send'), isFalse);
        expect(tester.terminalState.containsText('[ Submit ]'), isFalse);

        for (var i = 0; i < 5; i++) {
          await tester.sendTab();
        }

        expect(tester.terminalState.containsText('Custom send'), isTrue);
        await tester.sendEnter();
        expect(submitted, isNotNull);
        expect(submitted!.keys.toList(), [
          'start',
          'finish-1',
          'finish-2',
          'finish-3',
          'finish-4',
          'finish-5',
        ]);
      },
    );
  });

  test(
    'paginated field set changes reset vertical scroll to the top',
    () async {
      await testNocterm('paginated scroll reset', size: const Size(60, 10), (
        tester,
      ) async {
        await tester.pumpComponent(
          PaginatedForm(
            onSuccess: (_) => null,
            fieldSets: [
              FieldSet(name: 'First', children: _overflowFields('first')),
              FieldSet(name: 'Second', children: _overflowFields('second')),
            ],
          ),
        );

        await tester.sendKeyEvent(_ctrlX());
        await tester.sendKey(LogicalKey.end);
        expect(tester.terminalState.containsText('first-1'), isFalse);
        expect(tester.terminalState.containsText('first-5'), isTrue);
        await tester.sendKeyEvent(_ctrlX());

        for (var i = 0; i < 5; i++) {
          await tester.sendTab();
        }
        await tester.sendEnter();

        expect(tester.terminalState.containsText('Step 2/2: Second'), isTrue);
        expect(tester.terminalState.containsText('> second-1'), isTrue);
        expect(tester.terminalState.containsText('second-5'), isFalse);

        await tester.sendKeyEvent(_ctrlX());
        await tester.sendKey(LogicalKey.end);
        expect(tester.terminalState.containsText('second-5'), isTrue);
        await tester.sendKeyEvent(_ctrlX());

        for (var i = 0; i < 5; i++) {
          await tester.sendTab();
        }
        await tester.sendEnter();

        expect(tester.terminalState.containsText('Step 1/2: First'), isTrue);
        expect(tester.terminalState.containsText('> first-1'), isTrue);
        expect(tester.terminalState.containsText('first-5'), isFalse);
      });
    },
  );

  test('the pinned shell submit remains clickable during overflow', () async {
    var submitted = false;

    await testNocterm('pinned submit click', size: const Size(60, 10), (
      tester,
    ) async {
      await tester.pumpComponent(
        RotatingForm(
          onSuccess: (_) {
            submitted = true;
            return null;
          },
          fieldSets: [FieldSet(name: 'Tap', children: _overflowFields('tap'))],
        ),
      );

      await tester.sendKeyEvent(_ctrlX());
      await tester.sendKey(LogicalKey.end);
      await tester.sendKeyEvent(_ctrlX());
      final submit = tester.terminalState.findText('[ Submit ]').single;
      await tester.tap(submit.x + 2, submit.y);

      expect(submitted, isTrue);
    });
  });

  test('scrolling does not change submission values or ordering', () async {
    Map<String, Object?>? submitted;

    await testNocterm(
      'overflow submission semantics',
      size: const Size(60, 10),
      (tester) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (values) {
              submitted = values;
              return null;
            },
            children: _overflowFields('submit'),
          ),
        );

        await tester.enterText('x');
        await tester.sendKeyEvent(_ctrlX());
        await tester.sendKey(LogicalKey.end);
        await tester.sendKeyEvent(_ctrlX());
        for (var i = 0; i < 5; i++) {
          await tester.sendTab();
        }
        await tester.sendEnter();

        expect(submitted, isNotNull);
        expect(submitted!.keys.toList(), [
          'submit-1',
          'submit-2',
          'submit-3',
          'submit-4',
          'submit-5',
        ]);
        expect(submitted!['submit-1'], 'x');
      },
    );
  });
}

class _NestedOverflowingColumn extends StatelessComponent {
  const _NestedOverflowingColumn();

  @override
  Component build(BuildContext context) {
    return const SizedBox(
      height: 1,
      child: Column(children: [Text('nested first'), Text('nested second')]),
    );
  }
}

class _DynamicHeightNote extends StatefulComponent {
  const _DynamicHeightNote({this.initialRows = 0});

  final int initialRows;

  @override
  State<_DynamicHeightNote> createState() => _DynamicHeightNoteState();
}

class _DynamicHeightNoteState extends State<_DynamicHeightNote> {
  late var _rows = component.initialRows;

  void setRows(int rows) {
    setState(() => _rows = rows);
  }

  @override
  Component build(BuildContext context) {
    return SizedBox(height: _rows.toDouble());
  }
}

List<TestTextField> _overflowFields(String prefix) {
  return [for (var i = 1; i <= 5; i++) TestTextField(label: '$prefix-$i')];
}

String? _noopSubmit(Map<String, Object?> values) => null;

class _ResizableHost extends StatefulComponent {
  const _ResizableHost({required this.initialHeight, required this.child});

  final double initialHeight;
  final Component child;

  @override
  State<_ResizableHost> createState() => _ResizableHostState();
}

class _ResizableHostState extends State<_ResizableHost> {
  late double _height = component.initialHeight;

  void resize(double height) {
    setState(() => _height = height);
  }

  @override
  Component build(BuildContext context) {
    return SizedBox(height: _height, child: component.child);
  }
}
