import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:test/test.dart';

const _artifactPages = {
  'single-form-continuous-editing.gif':
      'site/src/content/docs/explanation/forms/single-form.md',
  'paginated-form-state-retention.gif':
      'site/src/content/docs/explanation/forms/paginated-form.md',
  'rotating-form-destructive-switch.gif':
      'site/src/content/docs/explanation/forms/rotating-form.md',
};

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

void main() {
  test(
    'the docs visual generator produces optimized explanatory form GIFs',
    timeout: const Timeout(Duration(seconds: 120)),
    () async {
      final outputDir = Directory.systemTemp.createTempSync(
        'noctua-docs-visuals-test',
      );
      addTearDown(() {
        if (outputDir.existsSync()) {
          outputDir.deleteSync(recursive: true);
        }
      });

      final result = await Process.run(Platform.resolvedExecutable, [
        'run',
        'tool/generate_docs_visuals.dart',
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

      for (final artifactName in _artifactPages.keys) {
        final artifact = File(
          '${outputDir.path}${Platform.pathSeparator}$artifactName',
        );
        expect(
          artifact.existsSync(),
          isTrue,
          reason: 'missing generated artifact $artifactName',
        );

        final bytes = artifact.readAsBytesSync();
        final committedArtifact = File(
          'site/public/assets/forms/$artifactName',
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
        expect(
          bytes.length >= 6 &&
              bytes[0] == 0x47 &&
              bytes[1] == 0x49 &&
              bytes[2] == 0x46 &&
              bytes[3] == 0x38 &&
              bytes[4] == 0x39 &&
              bytes[5] == 0x61,
          isTrue,
          reason: '$artifactName is not a GIF89a file',
        );
        expect(
          bytes.length,
          lessThan(400 * 1024),
          reason: '$artifactName should remain documentation-sized',
        );

        final decoded = img.decodeGif(bytes);
        expect(decoded, isNotNull, reason: '$artifactName did not decode');
        final gif = decoded!;

        expect(
          gif.numFrames,
          greaterThanOrEqualTo(10),
          reason: '$artifactName should show a sequence of behavior',
        );
        expect(gif.width, inInclusiveRange(480, 800));
        expect(gif.height, inInclusiveRange(96, 420));

        final duration = gif.frames.fold<int>(
          0,
          (total, frame) => total + frame.frameDuration,
        );
        expect(
          duration,
          inInclusiveRange(6000, 9000),
          reason: '$artifactName should use deliberate short-loop pacing',
        );

        final distinctFrames = <List<int>>[];
        for (final frame in gif.frames) {
          final bytes = frame.getBytes(order: img.ChannelOrder.rgba);
          if (!distinctFrames.any((seen) => _sameBytes(seen, bytes))) {
            distinctFrames.add(bytes);
          }
        }
        expect(
          distinctFrames.length,
          greaterThanOrEqualTo(5),
          reason: '$artifactName frames should visibly change',
        );
      }
    },
  );

  test('the form explanations embed the generated artifacts', () {
    for (final entry in _artifactPages.entries) {
      final document = File(entry.value).readAsStringSync();
      expect(
        document,
        contains('/assets/forms/${entry.key}'),
        reason: '${entry.value} does not embed ${entry.key}',
      );
    }
  });

  test(
    'the forms index teaches capture interpretation without embedding them',
    () {
      final document = File('site/src/content/docs/explanation/forms/index.md')
          .readAsStringSync();

      expect(document, contains('## Reading the behavior captures'));
      expect(document, contains('/explanation/forms/single-form/'));
      expect(document, contains('/explanation/forms/paginated-form/'));
      expect(document, contains('/explanation/forms/rotating-form/'));
      for (final artifactName in _artifactPages.keys) {
        expect(
          document,
          isNot(contains('/assets/forms/$artifactName')),
          reason:
              'the forms index should link rather than duplicate $artifactName',
        );
      }
    },
  );

  test('the form explanations lead with captures and show exact source', () {
    final sourceMarkers = {
      'single-form-continuous-editing.gif': [
        "label: 'release name'",
        "placeholder: 'aurora'",
        "label: 'maintainer email'",
        "placeholder: 'you@example.com'",
        "label: 'publish release notes'",
      ],
      'paginated-form-state-retention.gif': [
        "name: 'Welcome'",
        "label: 'display name'",
        "placeholder: 'Ada Lovelace'",
        "label: 'team name'",
        "label: 'share anonymous usage data'",
      ],
      'rotating-form-destructive-switch.gif': [
        "name: 'Profile'",
        "label: 'display name'",
        "label: 'email notifications'",
        "label: 'push notifications'",
        "label: 'current passphrase'",
      ],
    };

    for (final entry in _artifactPages.entries) {
      final document = File(entry.value).readAsStringSync();
      final artifactIndex = document.indexOf('/assets/forms/${entry.key}');
      final firstSectionIndex = document.indexOf('\n## ');
      final sourceIndex = document.indexOf(
        '## The capture uses this exact form',
      );

      expect(artifactIndex, greaterThan(-1), reason: entry.key);
      expect(
        artifactIndex,
        lessThan(firstSectionIndex),
        reason:
            '${entry.key} should appear before the first explanatory section',
      );
      expect(
        sourceIndex,
        greaterThan(artifactIndex),
        reason:
            '${entry.value} should show exact capture source after the semantics',
      );
      for (final marker in sourceMarkers[entry.key]!) {
        expect(
          document,
          contains(marker),
          reason: '${entry.value} capture source is missing $marker',
        );
      }
    }
  });
}
