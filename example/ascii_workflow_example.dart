import 'dart:io';

import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';

import 'submission_session.dart';

/// The ambient color themes offered by the example's second CLI argument.
///
/// The workflow shell treatment controls ASCII progress chrome only. This
/// ambient [TuiThemeData] remains the sole source of colors.
const asciiWorkflowColorThemes = <({String name, TuiThemeData data})>[
  (name: 'dark', data: TuiThemeData.dark),
  (name: 'light', data: TuiThemeData.light),
  (name: 'nord', data: TuiThemeData.nord),
  (name: 'dracula', data: TuiThemeData.dracula),
  (name: 'catppuccinMocha', data: TuiThemeData.catppuccinMocha),
  (name: 'gruvboxDark', data: TuiThemeData.gruvboxDark),
];

/// Returns the ambient color theme named [name], or null when it is unknown.
TuiThemeData? asciiWorkflowColorThemeForName(String name) {
  for (final entry in asciiWorkflowColorThemes) {
    if (entry.name == name) {
      return entry.data;
    }
  }
  return null;
}

/// Returns a paginated workflow shell treatment named [name].
///
/// The example intentionally accepts only treatments with honest paginated
/// progress surfaces. Submission-only treatments such as Pipeline Runner are
/// rejected here rather than being applied to a surface they do not own.
AsciiShellTreatment? asciiWorkflowShellTreatmentForName(String name) {
  return switch (name) {
    'stepRail' => AsciiShellTreatment.stepRail,
    'breadcrumbWizard' => AsciiShellTreatment.breadcrumbWizard,
    'milestoneLine' => AsciiShellTreatment.milestoneLine,
    _ => null,
  };
}

/// Builds an interactive paginated workflow-shell treatment demonstration.
///
/// Step Rail is the default. Breadcrumb Wizard and Milestone Line can be
/// selected through the CLI. The treatment owns shell progress chrome while
/// the field bodies deliberately use the neutral Classic Plus skin. Navigation
/// order, retained answers, focus ownership, and submission behavior remain
/// the ordinary [PaginatedForm] behavior.
NoctermApp buildAsciiWorkflowExample({
  AsciiShellTreatment shellTreatment = AsciiShellTreatment.stepRail,
  TuiThemeData colorTheme = TuiThemeData.dark,
  SubmissionSuccessHandler<Map<String, Object?>>? onSuccess,
}) {
  return NoctermApp(
    title: 'ASCII workflow shell example',
    theme: colorTheme,
    child: AsciiThemeScope(
      profile: AsciiThemeProfile(
        skin: AsciiSkins.classicPlus,
        shellTreatment: shellTreatment,
      ),
      child: SubmissionSession<Map<String, Object?>>(
        titleFor: (_) => 'ASCII workflow submitted',
        valuesFor: (values) => values,
        builder: (submit) => PaginatedForm(
          width: PaginatedFormWidth.full,
          structureTheme: PaginatedFormStructureTheme.minimal,
          submitLabel: 'Complete handoff',
          onSuccess: (values) {
            onSuccess?.call(values);
            submit(values);
            return null;
          },
          fieldSets: [
            FieldSet(
              name: 'Profile',
              children: [
                FormNote(
                  'Neutral field chrome: the workflow treatment owns progress outside the fields and does not distort ordinary editors.',
                  label: 'Neutral field chrome',
                  maxLines: 2,
                ),
                TextInput(
                  label: 'operator name',
                  initialValue: 'Ada Lovelace',
                  width: 30,
                ),
              ],
            ),
            FieldSet(
              name: 'Contact',
              children: [
                TextInput(
                  label: 'email',
                  initialValue: 'ada@example.com',
                  width: 30,
                ),
                ConfirmField(label: 'send receipt', initialValue: 'yes'),
              ],
            ),
            FieldSet(
              name: 'Review',
              children: [
                MultilineTextInput(
                  label: 'handoff notes',
                  initialValue: 'ready for review',
                  width: 42,
                  maxLines: 3,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> main(List<String> args) async {
  final treatmentName = args.isEmpty ? 'stepRail' : args[0];
  final colorThemeName = args.length < 2 ? 'dark' : args[1];
  final shellTreatment = asciiWorkflowShellTreatmentForName(treatmentName);
  final colorTheme = asciiWorkflowColorThemeForName(colorThemeName);

  if (args.length > 2 || shellTreatment == null || colorTheme == null) {
    stderr.writeln(
      'Usage: dart run example/ascii_workflow_example.dart '
      '[stepRail|breadcrumbWizard|milestoneLine] '
      '[dark|light|nord|dracula|catppuccinMocha|gruvboxDark]',
    );
    exitCode = 64;
    return;
  }

  await runApp(
    buildAsciiWorkflowExample(
      shellTreatment: shellTreatment,
      colorTheme: colorTheme,
    ),
  );
}
