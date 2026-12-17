import 'dart:io';

import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

void main() {
  test(
    'keyboard picker navigates parent and child then selects a file path',
    () async {
      final root = Directory.systemTemp.createTempSync('file-picker-test-');
      try {
        final child = Directory('${root.path}${Platform.pathSeparator}child')
          ..createSync();
        final file = File('${child.path}${Platform.pathSeparator}asset.txt')
          ..writeAsStringSync('contents are not loaded by the picker');

        await testNocterm('keyboard file picker', (tester) async {
          await tester.pumpComponent(
            SingleFilePickerField(label: 'asset', startDirectory: root.path),
          );

          final state = tester.findState<SingleFilePickerFieldState>();
          expect(state.currentDirectoryPath, root.path);
          expect(tester.terminalState.containsText('asset'), isTrue);
          expect(tester.terminalState.containsText('child'), isTrue);

          await tester.sendEnter();
          expect(state.currentDirectoryPath, child.path);

          await tester.sendEnter();
          expect(
            state.readValue(),
            FilePathValue(file.path, expectedKind: FileSelectionKind.any),
          );

          await tester.sendBackspace();
          expect(state.currentDirectoryPath, root.path);
        });
      } finally {
        root.deleteSync(recursive: true);
      }
    },
  );

  test(
    'picker preserves forward slash path style when navigating entries',
    () async {
      final root = Directory.systemTemp.createTempSync(
        'file-picker-path-style-test-',
      );
      try {
        final child = Directory('${root.path}${Platform.pathSeparator}child')
          ..createSync();
        File('${child.path}${Platform.pathSeparator}asset.txt')
            .writeAsStringSync('contents');
        final startDirectory = root.path.replaceAll('\\', '/');

        await testNocterm('file picker path style', (tester) async {
          await tester.pumpComponent(
            SingleFilePickerField(
              label: 'asset',
              startDirectory: startDirectory,
            ),
          );

          final state = tester.findState<SingleFilePickerFieldState>();
          expect(state.currentDirectoryPath, startDirectory);

          await tester.sendEnter();
          expect(state.currentDirectoryPath, '$startDirectory/child');

          await tester.sendEnter();
          expect(
            state.readValue(),
            FilePathValue('$startDirectory/child/asset.txt'),
          );

          await tester.sendBackspace();
          expect(state.currentDirectoryPath, startDirectory);
        });
      } finally {
        root.deleteSync(recursive: true);
      }
    },
  );

  test(
    'multiple picker selection is ordered and deduplicates equivalent paths',
    () async {
      final root = Directory.systemTemp.createTempSync('multi-picker-test-');
      try {
        final first = File('${root.path}${Platform.pathSeparator}a.txt')
          ..writeAsStringSync('a');
        final second = File('${root.path}${Platform.pathSeparator}b.txt')
          ..writeAsStringSync('b');

        await testNocterm('multiple file picker', (tester) async {
          await tester.pumpComponent(
            MultiFilePickerField(label: 'assets', startDirectory: root.path),
          );

          await tester.sendEnter();
          await tester.sendArrowDown();
          await tester.sendEnter();
          await tester.sendArrowUp();
          await tester.sendEnter();

          final state = tester.findState<MultiFilePickerFieldState>();
          expect(state.readValue(), [
            FilePathValue(first.path),
            FilePathValue(second.path),
          ]);
          expect(state.paths, [first.path, second.path]);
        });
      } finally {
        root.deleteSync(recursive: true);
      }
    },
  );

  test('single picker scrolls its window so entries beyond maxEntries are reachable', () async {
    final root = Directory.systemTemp.createTempSync(
      'single-picker-window-test-',
    );
    try {
      late File lastFile;
      for (var i = 0; i < 9; i++) {
        final file = File(
          '${root.path}${Platform.pathSeparator}f${i.toString().padLeft(2, '0')}.txt',
        )..writeAsStringSync('$i');
        if (i == 8) lastFile = file;
      }

      await testNocterm('single picker window', (tester) async {
        await tester.pumpComponent(
          SingleFilePickerField(
            label: 'asset',
            startDirectory: root.path,
            maxEntries: 4,
          ),
        );

        expect(tester.terminalState.containsText('f08.txt'), isFalse);
        for (var i = 0; i < 8; i++) {
          await tester.sendArrowDown();
        }
        expect(tester.terminalState.containsText('f08.txt'), isTrue);

        await tester.sendEnter();
        expect(
          tester.findState<SingleFilePickerFieldState>().readValue(),
          FilePathValue(lastFile.path),
        );
      });
    } finally {
      root.deleteSync(recursive: true);
    }
  });

  test('multiple picker scrolls its window so entries beyond maxEntries are reachable', () async {
    final root = Directory.systemTemp.createTempSync(
      'multi-picker-window-test-',
    );
    try {
      late File lastFile;
      for (var i = 0; i < 9; i++) {
        final file = File(
          '${root.path}${Platform.pathSeparator}f${i.toString().padLeft(2, '0')}.txt',
        )..writeAsStringSync('$i');
        if (i == 8) lastFile = file;
      }

      await testNocterm('multiple picker window', (tester) async {
        await tester.pumpComponent(
          MultiFilePickerField(
            label: 'assets',
            startDirectory: root.path,
            maxEntries: 4,
          ),
        );

        expect(tester.terminalState.containsText('f08.txt'), isFalse);
        for (var i = 0; i < 8; i++) {
          await tester.sendArrowDown();
        }
        expect(tester.terminalState.containsText('f08.txt'), isTrue);

        await tester.sendEnter();
        expect(tester.findState<MultiFilePickerFieldState>().paths, [
          lastFile.path,
        ]);
      });
    } finally {
      root.deleteSync(recursive: true);
    }
  });

  test(
    'picker selects directories only when the configured kind allows them',
    () async {
      final root = Directory.systemTemp.createTempSync(
        'directory-picker-test-',
      );
      try {
        final child = Directory('${root.path}${Platform.pathSeparator}child')
          ..createSync();
        File('${root.path}${Platform.pathSeparator}file.txt').createSync();

        await testNocterm('directory picker kind', (tester) async {
          await tester.pumpComponent(
            SingleFilePickerField(
              label: 'target directory',
              startDirectory: root.path,
              selectionKind: FileSelectionKind.directory,
            ),
          );

          final state = tester.findState<SingleFilePickerFieldState>();
          await tester.sendKey(LogicalKey.space);
          expect(
            state.readValue(),
            FilePathValue(
              child.path,
              expectedKind: FileSelectionKind.directory,
            ),
          );

          await tester.sendArrowDown();
          await tester.sendKey(LogicalKey.space);
          expect(state.selectedPath, child.path);
        });
      } finally {
        root.deleteSync(recursive: true);
      }
    },
  );
}
