import 'dart:io';

import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

AsciiSkin fileFieldTestSkin() {
  AsciiFrameGlyphs frame(String horizontal) {
    return AsciiFrameGlyphs(
      topLeft: '%',
      topRight: '%',
      bottomLeft: '%',
      bottomRight: '%',
      horizontal: horizontal,
      vertical: '!',
    );
  }

  return AsciiSkin(
    controlFrame: frame('-'),
    focusedControlFrame: frame('='),
    shellFrame: frame('-'),
    focusedShellFrame: frame('='),
    horizontalDivider: '-',
    verticalDivider: '!',
    focusMarker: '!',
    radioSelected: '(*)',
    radioUnselected: '( )',
    checkboxChecked: '[#]',
    checkboxUnchecked: '[-]',
    selectOpen: '^',
    selectClosed: 'v',
    rangeStart: '[',
    rangeEnd: ']',
    rangeFill: '=',
    rangeEmpty: '-',
    rangeKnob: 'o',
    rangeScaleTick: '|',
    stepperDecrement: '[-]',
    stepperIncrement: '[+]',
    progressFilled: '#',
    progressEmpty: '-',
    stepDone: '[x]',
    stepCurrent: '[>]',
    stepUpcoming: '[ ]',
    passwordMask: '*',
    ellipsis: '...',
    treeBranch: '+>',
    treeLastBranch: 'L>',
    treeVertical: '|',
    selectedSwatchMarker: '*',
    validationMarker: '-',
    actionPrefix: '[',
    actionSuffix: ']',
    controlBorderArrangement: AsciiControlBorderArrangement.fullBox,
  );
}

void main() {
  group('universal ASCII skins', () {
    test(
      'typed file path input uses the skin frame and preserves editing',
      () async {
        await testNocterm('ascii typed file path', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: const FilePathInput(
                label: 'artifact',
                initialValue: 'build/out',
                width: 20,
              ),
            ),
          );

          expect(tester.terminalState.containsText('> artifact'), isTrue);
          expect(tester.terminalState.containsText('+${'=' * 18}+'), isTrue);
          expect(tester.terminalState.containsText('┏'), isFalse);
          expect(tester.terminalState.containsText('╭'), isFalse);

          await tester.enterText('/final.txt');
          expect(
            tester.findState<FilePathInputState>().readValue(),
            const FilePathValue('build/out/final.txt'),
          );

          await tester.sendKeyEvent(
            const KeyboardEvent(
              logicalKey: LogicalKey.keyU,
              modifiers: ModifierKeys(ctrl: true),
            ),
          );
          expect(tester.findState<FilePathInputState>().readValue(), isNull);
        });
      },
    );

    test(
      'typed path mouse cursor positioning survives ASCII framing',
      () async {
        await testNocterm('ascii typed path mouse regression', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.pathExplorer,
              child: const FilePathInput(
                label: 'artifact',
                initialValue: 'abcdef',
                width: 24,
              ),
            ),
          );

          await tester.tap(2, 2);
          await tester.enterText('Z');

          expect(tester.findState<FilePathInputState>().text, 'Zabcdef');
        });
      },
    );

    test(
      'representative foundational skins route picker frame glyphs',
      () async {
        final cases = <AsciiThemeProfile, String>{
          AsciiThemePresets.classicPlus: '+${'=' * 32}+',
          AsciiThemePresets.softSlash: '/${'=' * 32}\\',
          AsciiThemePresets.dotMatrix: '.${'=' * 32}.',
          AsciiThemePresets.hashWall: '#${'=' * 32}#',
          AsciiThemePresets.starConsole: '*${'=' * 32}*',
          AsciiThemePresets.caretGate: '<${'=' * 32}>',
        };

        for (final entry in cases.entries) {
          final root = Directory.systemTemp.createTempSync(
            'ascii-skin-picker-',
          );
          try {
            await testNocterm('ascii picker skin ${entry.key}', (tester) async {
              await tester.pumpComponent(
                AsciiThemeScope(
                  profile: entry.key,
                  child: FilePickerInput(
                    label: 'asset',
                    startDirectory: root.path,
                    width: 34,
                  ),
                ),
              );

              expect(tester.terminalState.containsText(entry.value), isTrue);
              expect(tester.terminalState.containsText('┏'), isFalse);
              expect(tester.terminalState.containsText('╭'), isFalse);
              expect(tester.terminalState.containsText('•'), isFalse);
            });
          } finally {
            root.deleteSync(recursive: true);
          }
        }
      },
    );

    test(
      'picker rows route focus, selection, and tree markers through skin data',
      () async {
        final root = Directory.systemTemp.createTempSync(
          'ascii-custom-picker-',
        );
        try {
          File('${root.path}${Platform.pathSeparator}asset.txt')
              .writeAsStringSync('asset');

          await testNocterm('ascii custom picker skin', (tester) async {
            await tester.pumpComponent(
              AsciiThemeScope(
                profile: AsciiThemeProfile(
                  skin: fileFieldTestSkin(),
                  componentTreatments: const [
                    AsciiComponentTreatment.pathExplorer,
                  ],
                ),
                child: FilePickerInput(
                  label: 'asset',
                  startDirectory: root.path,
                  width: 60,
                ),
              ),
            );

            expect(
              tester.terminalState.getText(),
              contains('! L> [-] asset.txt'),
            );

            await tester.sendKey(LogicalKey.space);
            expect(
              tester.terminalState.getText(),
              contains('! L> [#] asset.txt'),
            );
          });
        } finally {
          root.deleteSync(recursive: true);
        }
      },
    );

    test(
      'pipe ledger and underscore arrangements shape picker chrome',
      () async {
        for (final profile in [
          AsciiThemePresets.pipeLedger,
          AsciiThemePresets.underscoreTypeform,
        ]) {
          final root = Directory.systemTemp.createTempSync(
            'ascii-layout-picker-',
          );
          try {
            await testNocterm('ascii picker arrangement $profile', (
              tester,
            ) async {
              await tester.pumpComponent(
                AsciiThemeScope(
                  profile: profile,
                  child: FilePickerInput(
                    label: 'asset',
                    startDirectory: root.path,
                    width: 30,
                  ),
                ),
              );

              expect(tester.terminalState.containsText('┏'), isFalse);
              expect(tester.terminalState.containsText('╭'), isFalse);
              expect(tester.terminalState.containsText('•'), isFalse);
              if (profile == AsciiThemePresets.pipeLedger) {
                final output = tester.terminalState.getText();
                expect(output.contains('|'), isTrue);
              } else {
                expect(tester.terminalState.containsText('_' * 30), isTrue);
              }
            });
          } finally {
            root.deleteSync(recursive: true);
          }
        }
      },
    );
  });

  group('Path Explorer', () {
    test('renders an honest current-directory tree with breadcrumbs and skin markers', () async {
      final root = Directory.systemTemp.createTempSync('ascii-tree-picker-');
      try {
        Directory('${root.path}${Platform.pathSeparator}child').createSync();
        File('${root.path}${Platform.pathSeparator}asset.txt')
            .writeAsStringSync('asset');

        await testNocterm(
          'ascii path explorer tree',
          size: const Size(100, 30),
          (tester) async {
            await tester.pumpComponent(
              AsciiThemeScope(
                profile: AsciiThemePresets.pathExplorer,
                child: FilePickerInput(
                  label: 'asset',
                  startDirectory: root.path,
                  width: 78,
                ),
              ),
            );

            final output = tester.terminalState.getText();
            expect(output, contains('path: ${root.path}'));
            expect(output, contains('+-'));
            expect(output, contains('child/'));
            expect(output, contains('[ ]'));
            expect(
              output,
              contains('Enter open/select - Space select - Backspace parent'),
            );
            expect(output, isNot(contains('•')));
          },
        );
      } finally {
        root.deleteSync(recursive: true);
      }
    });

    test('uses the composed ordinary skin without tree branches when another treatment owns no file anatomy', () async {
      final root = Directory.systemTemp.createTempSync('ascii-file-fallback-');
      try {
        File('${root.path}${Platform.pathSeparator}plain.txt')
            .writeAsStringSync('plain');

        await testNocterm('ascii file fallback', size: const Size(110, 30), (
          tester,
        ) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemeProfile(
                skin: AsciiSkins.softSlash,
                componentTreatments: const [
                  AsciiComponentTreatment.gaugeCluster,
                ],
              ),
              child: FilePickerInput(
                label: 'asset',
                startDirectory: root.path,
                width: 100,
              ),
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('/${'=' * 98}\\'));
          expect(output, contains('dir: ${root.path}'));
          expect(output, isNot(contains('+-')));
          expect(output, isNot(contains('•')));
        });
      } finally {
        root.deleteSync(recursive: true);
      }
    });

    test('falls back honestly without tree rows when the directory cannot be listed', () async {
      final root = Directory.systemTemp.createTempSync('ascii-picker-error-');
      try {
        final missing = '${root.path}${Platform.pathSeparator}missing';
        await testNocterm(
          'ascii path explorer listing fallback',
          size: const Size(110, 30),
          (tester) async {
            await tester.pumpComponent(
              AsciiThemeScope(
                profile: AsciiThemePresets.pathExplorer,
                child: FilePickerInput(
                  label: 'asset',
                  startDirectory: missing,
                  width: 100,
                ),
              ),
            );

            final output = tester.terminalState.getText();
            expect(output, contains('cannot list $missing'));
            expect(output, isNot(contains('+-')));
            expect(output, contains('+${'=' * 98}+'));
            expect(output, isNot(contains('┏')));
          },
        );
      } finally {
        root.deleteSync(recursive: true);
      }
    });

    test(
      'typed path inputs receive limited path and list affordances',
      () async {
        await testNocterm('ascii typed path affordances', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.pathExplorer,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FilePathInput(
                    label: 'artifact',
                    initialValue: 'one.txt',
                    selectionKind: FileSelectionKind.file,
                    width: 28,
                  ),
                  MultiFilePathInput(
                    label: 'attachments',
                    initialValues: ['one.txt', 'two.txt'],
                    width: 28,
                  ),
                ],
              ),
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('file path'));
          expect(output, contains('+- 1. one.txt'));
          expect(output, contains('+- 2. two.txt'));
          expect(output, isNot(contains('•')));
        });
      },
    );

    test(
      'preserves picker open, select, toggle, parent, and windowing behavior',
      () async {
        final root = Directory.systemTemp.createTempSync('ascii-picker-keys-');
        try {
          final child = Directory('${root.path}${Platform.pathSeparator}child')
            ..createSync();
          final picked = File(
            '${child.path}${Platform.pathSeparator}picked.txt',
          )..writeAsStringSync('picked');
          for (var i = 0; i < 8; i++) {
            File('${root.path}${Platform.pathSeparator}f$i.txt')
                .writeAsStringSync('$i');
          }

          await testNocterm('ascii picker interaction regression', (
            tester,
          ) async {
            final changes = <FilePathValue?>[];
            await tester.pumpComponent(
              AsciiThemeScope(
                profile: AsciiThemePresets.pathExplorer,
                child: FilePickerInput(
                  label: 'asset',
                  startDirectory: root.path,
                  maxEntries: 3,
                  onChanged: changes.add,
                ),
              ),
            );

            final state = tester.findState<FilePickerInputState>();
            expect(state.currentDirectoryPath, root.path);

            await tester.sendEnter();
            expect(state.currentDirectoryPath, child.path);

            await tester.sendEnter();
            expect(state.readValue(), FilePathValue(picked.path));
            expect(changes, [FilePathValue(picked.path)]);

            await tester.sendBackspace();
            expect(state.currentDirectoryPath, root.path);
          });

          await testNocterm('ascii multi picker interaction regression', (
            tester,
          ) async {
            await tester.pumpComponent(
              AsciiThemeScope(
                profile: AsciiThemePresets.pathExplorer,
                child: MultiFilePickerInput(
                  label: 'assets',
                  startDirectory: root.path,
                  maxEntries: 3,
                ),
              ),
            );

            expect(tester.terminalState.containsText('f7.txt'), isFalse);
            for (var i = 0; i < 8; i++) {
              await tester.sendArrowDown();
            }
            expect(tester.terminalState.containsText('f7.txt'), isTrue);

            await tester.sendKey(LogicalKey.space);
            final state = tester.findState<MultiFilePickerInputState>();
            expect(state.paths, hasLength(1));
            await tester.sendKey(LogicalKey.space);
            expect(state.paths, equals(<String>[]));
          });
        } finally {
          root.deleteSync(recursive: true);
        }
      },
    );

    test('preserves typed multi-path add and remove behavior', () async {
      await testNocterm('ascii multi path interaction regression', (
        tester,
      ) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.pathExplorer,
            child: const MultiFilePathInput(label: 'attachments'),
          ),
        );

        final state = tester.findState<MultiFilePathInputState>();
        await tester.enterText('one.txt');
        await tester.sendEnter();
        expect(state.paths, ['one.txt']);

        await tester.sendBackspace();
        expect(state.paths, equals(<String>[]));
      });
    });
  });

  group('strict ASCII and compatibility', () {
    test('controlled picker chrome is strict ASCII while Unicode user paths survive', () async {
      final root = Directory.systemTemp.createTempSync('ascii-unicode-picker-');
      const unicodeName = 'café-雪.txt';
      try {
        File('${root.path}${Platform.pathSeparator}$unicodeName')
            .writeAsStringSync('unicode');

        await testNocterm(
          'ascii picker strict chrome',
          size: const Size(100, 30),
          (tester) async {
            await tester.pumpComponent(
              AsciiThemeScope(
                profile: AsciiThemePresets.pathExplorer,
                child: FilePickerInput(
                  label: 'asset',
                  startDirectory: root.path,
                  width: 78,
                ),
              ),
            );

            final output = tester.terminalState.getText();
            expect(output, contains(unicodeName));
            final chromeOnly = output.replaceAll(unicodeName, '');
            for (final rune in chromeOnly.runes) {
              expect(
                rune,
                lessThanOrEqualTo(0x7f),
                reason:
                    'Noctua-owned picker chrome emitted non-ASCII rune U+${rune.toRadixString(16)}',
              );
            }
          },
        );
      } finally {
        root.deleteSync(recursive: true);
      }
    });

    test(
      'no scope preserves Unicode compatibility picker chrome exactly',
      () async {
        final root = Directory.systemTemp.createTempSync('compat-picker-');
        try {
          Directory('${root.path}${Platform.pathSeparator}child').createSync();

          await testNocterm('compatibility picker chrome', (tester) async {
            await tester.pumpComponent(
              FilePickerInput(
                label: 'asset',
                startDirectory: root.path,
                width: 70,
              ),
            );

            final output = tester.terminalState.getText();
            expect(output, contains('┏'));
            expect(output, contains('┓'));
            expect(output, contains('┗'));
            expect(output, contains('┛'));
            expect(
              output,
              contains('Enter open/select • Space select • Backspace parent'),
            );
            expect(output, contains('> [ ] / child'));
            expect(output, isNot(contains('+-')));
          });
        } finally {
          root.deleteSync(recursive: true);
        }
      },
    );
  });
}
