import 'dart:io';

import 'package:test/test.dart';

/// Builds a case-insensitive matcher for an avoided term and simple plural
/// inflections of its final word (`page`/`pages`, `entry`/`entries`).
RegExp avoidedTermPattern(String term) {
  final words = term.split(' ');
  final finalWord = words.last;
  final pluralFinalWord = finalWord.endsWith('y')
      ? '${finalWord.substring(0, finalWord.length - 1)}ies'
      : '${finalWord}s';

  String patternFor(List<String> variants) {
    return variants.map(RegExp.escape).join(r'\s+');
  }

  final singular = patternFor(words);
  final pluralWords = List.of(words);
  pluralWords[pluralWords.length - 1] = pluralFinalWord;
  final plural = patternFor(pluralWords);
  return RegExp('\\b(?:$singular|$plural)\\b', caseSensitive: false);
}

String normalizedPath(String path) => path.replaceAll('\\', '/');

/// Dart lines that can carry natural language: comments or string literals.
/// This prefilter keeps ordinary collection identifiers such as a local
/// `entries` variable from becoming false positives.
bool isNaturalLanguageDartLine(String line) {
  return line.contains('//') || line.contains("'") || line.contains('"');
}

/// Enforces `GLOSSARY.md` `_Avoid_` vocabulary on the domain surface:
/// test names, test labels, comments, doc comments, user-visible strings,
/// and current user-facing documentation.
///
/// Whole-word matches are exempted when the line — or a path — uses an
/// allowed non-domain meaning (map/directory/array entries, deprecated
/// compatibility API names, keyboard Page keys, document pages, or unrelated
/// pager/slideshow UI). Add a term to the whitelist only when it names a
/// different concept than a form's structural target.
void main() {
  test('avoided-term matcher catches case and simple inflections', () {
    final page = avoidedTermPattern('page');
    expect(page.hasMatch('page'), isTrue);
    expect(page.hasMatch('Pages'), isTrue);
    expect(page.hasMatch('pager'), isFalse);
    expect(page.hasMatch('PageUp'), isFalse);

    final entry = avoidedTermPattern('entry');
    expect(entry.hasMatch('entry'), isTrue);
    expect(entry.hasMatch('Entries'), isTrue);
    expect(entry.hasMatch('entrypoint'), isFalse);

    final glyphTheme = avoidedTermPattern('glyph theme');
    expect(glyphTheme.hasMatch('Glyph theme'), isTrue);
    expect(glyphTheme.hasMatch('glyph themes'), isTrue);
  });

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
    '|browser page|web page|landing page'
    // Deprecated constructor compatibility names must remain exact.
    '|Provide either fieldSets or pages'
    '|Provide either fieldSets or entries'
    // Filesystem listings legitimately contain directory entries.
    '|\\(no entries\\)'
    // "Page" is a verb in this incident-response submit label.
    '|Page on-call'
    // Documentation pages and the Man Page theme name are different concepts.
    '|This page is|This page records|Man Page'
    // Release changelogs have entries in the ordinary collection sense.
    '|move the entries',
    caseSensitive: false,
  );

  const exemptFiles = {
    // The array collector's own `entries` parameter is its domain name,
    // not a rotating-form field set.
    'example/array_collector_example.dart',
    // The themed gallery is a slideshow with filesystem picker entries; both
    // are different concepts from form field sets.
    'example/themed_component_gallery_prototype.dart',
    'test/themed_component_gallery_prototype_test.dart',
    // Historical documents record the vocabulary in force when written.
    'CHANGELOG.md',
    'docs/noctua_v1_spec.md',
    'docs/adr/0001-certified-and-compatibility-ambient-color-themes.md',
    'docs/adr/0002-unified-field-sets.md',
    // This file legitimately quotes the avoided tokens as patterns.
    'test/glossary_vocabulary_test.dart',
  };

  const exemptPrefixes = {
    // Research notes are historical evidence rather than current user-facing
    // domain documentation.
    'docs/research/',
  };

  bool exemptPath(String path) {
    final normalized = normalizedPath(path);
    return exemptFiles.contains(normalized) ||
        exemptPrefixes.any(normalized.startsWith);
  }

  Iterable<File> dartFiles() sync* {
    for (final dir in ['lib', 'test', 'example']) {
      for (final entity in Directory(
        dir,
      ).listSync(recursive: true).whereType<File>()) {
        if (entity.path.endsWith('.dart')) {
          yield entity;
        }
      }
    }
  }

  Iterable<File> markdownFiles() sync* {
    for (final path in ['README.md', 'CHANGELOG.md']) {
      final file = File(path);
      if (file.existsSync()) {
        yield file;
      }
    }
    for (final entity in Directory(
      'docs',
    ).listSync(recursive: true).whereType<File>()) {
      if (entity.path.endsWith('.md')) {
        yield entity;
      }
    }
  }

  test('glossary avoided terms stay out of the domain surface', () {
    final violations = <String>[];

    void scanFile(File entity, {required bool markdown}) {
      if (exemptPath(entity.path)) {
        return;
      }
      var lineNumber = 0;
      for (final line in entity.readAsLinesSync()) {
        lineNumber++;
        if (!markdown && !isNaturalLanguageDartLine(line)) {
          continue;
        }
        if (exemptions.hasMatch(line)) {
          continue;
        }
        for (final term in avoided) {
          if (avoidedTermPattern(term).hasMatch(line)) {
            violations.add('${entity.path}:$lineNumber: $term: $line');
          }
        }
      }
    }

    for (final file in dartFiles()) {
      scanFile(file, markdown: false);
    }
    for (final file in markdownFiles()) {
      scanFile(file, markdown: true);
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
