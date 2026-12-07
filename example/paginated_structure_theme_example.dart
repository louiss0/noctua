import 'dart:io';

import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';

import 'submission_session.dart';

/// The ambient color themes offered by the example's third CLI argument.
///
/// This is demonstration wiring only: [PaginatedForm] selects a structural
/// theme and a width state, while the ambient [TuiThemeData] decides the
/// semantic colors those choices consume.
const paginatedStructureColorThemes = <({String name, TuiThemeData data})>[
  (name: 'dark', data: TuiThemeData.dark),
  (name: 'light', data: TuiThemeData.light),
  (name: 'nord', data: TuiThemeData.nord),
  (name: 'dracula', data: TuiThemeData.dracula),
  (name: 'catppuccinMocha', data: TuiThemeData.catppuccinMocha),
  (name: 'gruvboxDark', data: TuiThemeData.gruvboxDark),
];

/// Returns the ambient color theme named [name], or null when [name] does not
/// match one of [paginatedStructureColorThemes].
TuiThemeData? paginatedStructureColorThemeForName(String name) {
  for (final entry in paginatedStructureColorThemes) {
    if (entry.name == name) {
      return entry.data;
    }
  }
  return null;
}

/// Builds the example app for a structural theme, width state, and ambient
/// color theme.
NoctermApp buildPaginatedStructureThemeExample({
  PaginatedFormWidth width = PaginatedFormWidth.wide,
  PaginatedFormStructureTheme structureTheme =
      PaginatedFormStructureTheme.cardShell,
  TuiThemeData colorTheme = TuiThemeData.dark,
  void Function(Map<String, Object?>)? onSubmit,
}) {
  return NoctermApp(
    title: 'Paginated structure theme example',
    theme: colorTheme,
    child: SubmissionSession<Map<String, Object?>>(
      titleFor: (_) => 'Submitted values',
      valuesFor: (values) => values,
      builder: (submit) => PaginatedForm(
        width: width,
        structureTheme: structureTheme,
        onSubmit: (values) {
          onSubmit?.call(values);
          submit(values);
        },
        pages: [
          FormPage(
            title: 'Profile',
            children: [
              TextInput(
                label: 'full name',
                placeholder: 'Ada Lovelace',
                width: 42,
              ),
              SizedBox(height: 1),
              EmailInput(
                label: 'email',
                placeholder: 'ada@example.com',
                width: 42,
              ),
            ],
          ),
          FormPage(
            title: 'Preferences',
            children: [
              RadioList<String>(
                label: 'primary interest',
                initialValue: 'cli',
                options: [
                  ChoiceOption(value: 'cli', label: 'Command-line tools'),
                  ChoiceOption(value: 'ui', label: 'Terminal user interfaces'),
                  ChoiceOption(value: 'services', label: 'Backend services'),
                ],
              ),
              SizedBox(height: 1),
              YesNoField(label: 'subscribe to updates'),
            ],
          ),
          FormPage(
            title: 'Notes',
            children: [
              MultilineTextInput(
                label: 'anything else',
                placeholder: 'Notes, constraints, or questions',
                width: 48,
                maxLines: 3,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

Future<void> main(List<String> args) async {
  final structureName = args.isEmpty ? 'cardShell' : args[0];
  final widthName = args.length < 2 ? 'wide' : args[1];
  final colorThemeName = args.length < 3 ? 'dark' : args[2];

  PaginatedFormStructureTheme? structureTheme;
  for (final value in PaginatedFormStructureTheme.values) {
    if (value.name == structureName) {
      structureTheme = value;
    }
  }

  PaginatedFormWidth? width;
  for (final value in PaginatedFormWidth.values) {
    if (value.name == widthName) {
      width = value;
    }
  }

  final colorTheme = paginatedStructureColorThemeForName(colorThemeName);

  if (structureTheme == null || width == null || colorTheme == null) {
    stderr.writeln(
      'Usage: dart run example/paginated_structure_theme_example.dart '
      '[cardShell|minimal|summaryAside|stepperHeader|modalFrame|inverseBands] '
      '[compact|wide|full] '
      '[dark|light|nord|dracula|catppuccinMocha|gruvboxDark]',
    );
    exitCode = 64;
    return;
  }

  await runApp(
    buildPaginatedStructureThemeExample(
      width: width,
      structureTheme: structureTheme,
      colorTheme: colorTheme,
    ),
  );
}
