import 'dart:io';

import 'package:test/test.dart';

/// Enforces `GLOSSARY.md` `_Avoid_` vocabulary on the domain surface:
/// test names, test labels, comments, doc comments, and user-visible
/// strings in lib/, test/, and example/.
///
/// Whole-word matches are exempted when the line — or a path — uses an
/// allowed non-domain meaning (map/directory/array entries, deprecated
/// compatibility API names, keyboard Page keys). Add a term to the
/// whitelist only when it names a different concept than a form's
/// structural target.
void main() {
  final glossary = File('GLOSSARY.md').readAsStringSync();
  final avoidMatch = RegExp('_Avoid_:\\s*([^\\n]+)').firstMatch(glossary);
  final avoided = avoidMatch!
      .group(1)!
      .split(',')
      .map((term) => term.trim().toLowerCase())
      .toList();

  // Lines matching any of these patterns use the token for a different
  // concept and are not structural-vocabulary violations.
  final exemptions = RegExp(
    'Deprecated|deprecated'
    '|FormPage|RotatingFormEntry|FormPageScope'
    '|setActivePage|setActiveEntry'
    '|activePageIndex|activeEntryIndex|activeEntryName'
    '|pageIndex|pageTitles|entryNames'
    '|\\.entries|entries:|_entries\\b|maxEntries|auditEntr'
    '|answer entr|map entr|entry\\.key|entry\\.value'
    '|entry key|entry value'
    '|directory entr|highlighted entry'
    // Generic iteration over collections: `final entry in`,
    // `(entry) =>`, or member access like `entry.name`.
    '|final entry|\\(entry\\)|entry\\.'
    // Strings where page/entry mean their ordinary words.
    '|status-page|results per page|PgUp|PgDn'
    '|Page Up|Page Down|PageUp|PageDown'
    '|browser page|web page|landing page',
  );

  const exemptFiles = {
    // The array collector's own `entries` parameter is its domain name,
    // not a rotating-form field set.
    'example\\array_collector_example.dart',
    'example/array_collector_example.dart',
    // This file legitimately quotes the avoided tokens as patterns.
    'test\\glossary_vocabulary_test.dart',
    'test/glossary_vocabulary_test.dart',
  };

  test('glossary avoided terms stay out of the domain surface', () {
    final violations = <String>[];
    for (final dir in ['lib', 'test', 'example']) {
      for (final entity in Directory(
        dir,
      ).listSync(recursive: true).whereType<File>()) {
        if (!entity.path.endsWith('.dart') ||
            exemptFiles.contains(entity.path)) {
          continue;
        }
        var lineNumber = 0;
        for (final line in entity.readAsLinesSync()) {
          lineNumber++;
          if (exemptions.hasMatch(line)) {
            continue;
          }
          for (final term in avoided) {
            if (RegExp('\\b$term\\b').hasMatch(line)) {
              violations.add('${entity.path}:$lineNumber: $term: $line');
            }
          }
        }
      }
    }
    expect(
      violations,
      isEmpty,
      reason:
          'Glossary _Avoid_ terms leaked into the domain surface:\n'
          '${violations.join('\n')}',
    );
  });
}
