import 'dart:convert';
import 'dart:io';

import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';

/// The ambient color themes offered by the example's third CLI argument.
///
/// This is demonstration wiring only: [RotatingForm] selects a structural
/// theme and a width state, while the ambient [TuiThemeData] decides the
/// semantic colors those choices consume.
const rotatingColorThemes = <({String name, TuiThemeData data})>[
  (name: 'dark', data: TuiThemeData.dark),
  (name: 'light', data: TuiThemeData.light),
  (name: 'nord', data: TuiThemeData.nord),
  (name: 'dracula', data: TuiThemeData.dracula),
  (name: 'catppuccinMocha', data: TuiThemeData.catppuccinMocha),
  (name: 'gruvboxDark', data: TuiThemeData.gruvboxDark),
];

/// The CLI color-theme argument that defers palette selection to
/// [NoctermApp]'s automatic terminal-brightness detection.
const autoColorThemeName = 'auto';

/// Returns the ambient color theme named [name], or null when [name] does
/// not match one of [rotatingColorThemes].
TuiThemeData? rotatingColorThemeForName(String name) {
  for (final entry in rotatingColorThemes) {
    if (entry.name == name) {
      return entry.data;
    }
  }
  return null;
}

/// Builds the example app for a structural theme, width state, and ambient
/// color theme. A null [colorTheme] lets [NoctermApp] auto-detect the
/// terminal's brightness, matching a bare `NoctermApp`.
///
/// The entries demonstrate the per-entry overrides: Preferences rearranges
/// the shell to [RotatingFormStructureTheme.inverseBands] at compact width
/// with its own Submit label, and Security wraps only its own body in a
/// different ambient [TuiThemeData].
NoctermApp buildRotatingFormExample({
  RotatingFormWidth width = RotatingFormWidth.wide,
  RotatingFormStructureTheme structureTheme =
      RotatingFormStructureTheme.minimal,
  TuiThemeData? colorTheme,
  void Function(RotatingFormSubmission)? onSubmit,
  void Function(RotatingFormChange)? onFormChanged,
}) {
  return NoctermApp(
    title: 'Rotating form example',
    theme: colorTheme,
    child: RotatingForm(
      width: width,
      structureTheme: structureTheme,
      onSubmit: onSubmit ?? (_) {},
      onFormChanged: onFormChanged,
      entries: [
        const RotatingFormEntry(
          name: 'Profile',
          children: [
            TextInput(
              label: 'display name',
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
        RotatingFormEntry(
          name: 'Preferences',
          submitLabel: 'Save preferences',
          structureTheme: RotatingFormStructureTheme.inverseBands,
          width: RotatingFormWidth.compact,
          children: [
            RadioList<String>(
              label: 'accent',
              initialValue: 'auto',
              options: [
                ChoiceOption(value: 'auto', label: 'Follow terminal'),
                ChoiceOption(value: 'dark', label: 'Always dark'),
                ChoiceOption(value: 'light', label: 'Always light'),
              ],
            ),
            const SizedBox(height: 1),
            const YesNoField(label: 'weekly digest'),
          ],
        ),
        RotatingFormEntry(
          name: 'Security',
          theme: TuiThemeData.dracula,
          submitLabel: 'Rotate credentials',
          children: [
            const PasswordInput(label: 'current passphrase', width: 42),
            const SizedBox(height: 1),
            const PasswordInput(label: 'new passphrase', width: 42),
          ],
        ),
      ],
    ),
  );
}

Future<void> main(List<String> args) async {
  final structureName = args.isEmpty ? 'minimal' : args[0];
  final widthName = args.length < 2 ? 'wide' : args[1];
  final colorThemeName = args.length < 3 ? autoColorThemeName : args[2];

  RotatingFormStructureTheme? structureTheme;
  for (final value in RotatingFormStructureTheme.values) {
    if (value.name == structureName) {
      structureTheme = value;
    }
  }

  RotatingFormWidth? width;
  for (final value in RotatingFormWidth.values) {
    if (value.name == widthName) {
      width = value;
    }
  }

  // autoColorThemeName keeps the previous behavior: NoctermApp detects the
  // terminal's brightness. Any other name must resolve to a built-in color
  // theme.
  final TuiThemeData? colorTheme;
  if (colorThemeName == autoColorThemeName) {
    colorTheme = null;
  } else {
    colorTheme = rotatingColorThemeForName(colorThemeName);
  }

  if (structureTheme == null ||
      width == null ||
      (colorThemeName != autoColorThemeName && colorTheme == null)) {
    stderr.writeln(
      'Usage: dart run example/rotating_form_example.dart '
      '[minimal|cardShell|modalFrame|inverseBands] '
      '[compact|wide|full] '
      '[auto|dark|light|nord|dracula|catppuccinMocha|gruvboxDark]',
    );
    exitCode = 64;
    return;
  }

  RotatingFormSubmission? submission;
  await runApp(
    buildRotatingFormExample(
      width: width,
      structureTheme: structureTheme,
      colorTheme: colorTheme,
      onFormChanged: (change) {
        stderr.writeln(
          'Switched to "${change.activeName}" '
          '(index ${change.activeIndex}).',
        );
      },
      onSubmit: (value) {
        submission = value;
        shutdownApp();
      },
    ),
  );

  final value = submission;
  if (value != null) {
    stdout.writeln(
      'Submitted "${value.formName}" '
      '(index ${value.formIndex}):',
    );
    stdout.writeln(const JsonEncoder.withIndent('  ').convert(value.values));
  }
}
