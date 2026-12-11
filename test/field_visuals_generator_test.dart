import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:test/test.dart';

bool _sameBytes(List<int> left, List<int> right) {
  if (left.length != right.length) {
    return false;
  }
  for (var i = 0; i < left.length; i++) {
    if (left[i] != right[i]) {
      return false;
    }
  }
  return true;
}

List<File> _fieldDocuments() {
  final files = Directory('site/src/content/docs/explanation/fields')
      .listSync(recursive: true)
      .whereType<File>()
      .where(
        (file) =>
            file.path.endsWith('.md') &&
            !file.path.endsWith('${Platform.pathSeparator}index.md'),
      )
      .toList();
  files.sort((left, right) => left.path.compareTo(right.path));
  return files;
}

String _baseName(String path) {
  final separator = Platform.pathSeparator;
  final name = path.substring(path.lastIndexOf(separator) + 1);
  return name.substring(0, name.length - '.md'.length);
}

void main() {
  final documents = _fieldDocuments();

  test('the field catalog has the expected explanation documents', () {
    expect(documents, hasLength(18));
  });

  test(
    'the field visual generator produces deterministic static PNG images',
    timeout: const Timeout(Duration(seconds: 120)),
    () async {
      final outputDir = Directory.systemTemp.createTempSync(
        'noctua-field-visuals-test',
      );
      addTearDown(() {
        if (outputDir.existsSync()) {
          outputDir.deleteSync(recursive: true);
        }
      });

      final result = await Process.run(Platform.resolvedExecutable, [
        'run',
        'tool/generate_field_visuals.dart',
        '--output-dir',
        outputDir.path,
      ], workingDirectory: Directory.current.path);

      expect(
        result.exitCode,
        0,
        reason:
            'generator failed\nstdout: ${result.stdout}\n'
            'stderr: ${result.stderr}',
      );

      final generatedFiles = outputDir
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.png'))
          .toList();
      expect(generatedFiles, hasLength(documents.length));

      for (final document in documents) {
        final artifactName = '${_baseName(document.path)}.png';
        final artifact = File(
          '${outputDir.path}${Platform.pathSeparator}$artifactName',
        );
        expect(
          artifact.existsSync(),
          isTrue,
          reason: 'missing generated artifact $artifactName',
        );

        final bytes = artifact.readAsBytesSync();
        expect(
          bytes.length >= 8 &&
              bytes[0] == 0x89 &&
              bytes[1] == 0x50 &&
              bytes[2] == 0x4E &&
              bytes[3] == 0x47,
          isTrue,
          reason: '$artifactName is not a PNG file',
        );
        expect(
          bytes.length,
          lessThan(150 * 1024),
          reason: '$artifactName should remain documentation-sized',
        );

        final decoded = img.decodePng(bytes);
        expect(decoded, isNotNull, reason: '$artifactName did not decode');
        expect(decoded!.width, inInclusiveRange(48, 760));
        expect(decoded.height, inInclusiveRange(48, 360));

        final committedArtifact = File(
          'site/public/assets/fields/$artifactName',
        );
        expect(
          committedArtifact.existsSync(),
          isTrue,
          reason: 'missing committed artifact $artifactName',
        );
        expect(
          _sameBytes(committedArtifact.readAsBytesSync(), bytes),
          isTrue,
          reason: '$artifactName is stale; regenerate the committed artifact',
        );
      }
    },
  );

  test('the field asset catalog contains no GIFs', () {
    final assetsDirectory = Directory('site/public/assets/fields');
    if (!assetsDirectory.existsSync()) {
      return;
    }
    final gifs = assetsDirectory
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.toLowerCase().endsWith('.gif'));
    expect(gifs, isEmpty);
  });

  test('every field explanation leads with its static image', () {
    for (final document in documents) {
      final artifactName = '${_baseName(document.path)}.png';
      final content = document.readAsStringSync();
      final artifactReference = '](/assets/fields/$artifactName)';
      final artifactIndex = content.indexOf(artifactReference);
      final firstSectionIndex = content.indexOf('\n## ');

      expect(
        artifactIndex,
        greaterThan(-1),
        reason: '${document.path} does not embed $artifactName',
      );
      expect(
        artifactIndex,
        lessThan(firstSectionIndex),
        reason:
            '$artifactName should appear before the first explanatory section',
      );
      expect(
        artifactReference.allMatches(content).length,
        1,
        reason: '${document.path} embeds $artifactName more than once',
      );
    }
  });
}
