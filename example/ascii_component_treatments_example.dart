import 'dart:io';

import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';

import 'submission_session.dart';

/// The ambient color themes offered by the example's second CLI argument.
///
/// This example intentionally composes the same ASCII treatment with different
/// ordinary skins while leaving every color decision to [TuiThemeData].
const asciiComponentColorThemes = <({String name, TuiThemeData data})>[
  (name: 'dark', data: TuiThemeData.dark),
  (name: 'light', data: TuiThemeData.light),
  (name: 'nord', data: TuiThemeData.nord),
  (name: 'dracula', data: TuiThemeData.dracula),
  (name: 'catppuccinMocha', data: TuiThemeData.catppuccinMocha),
  (name: 'gruvboxDark', data: TuiThemeData.gruvboxDark),
];

/// Returns the ambient color theme named [name], or null when it is unknown.
TuiThemeData? asciiComponentColorThemeForName(String name) {
  for (final entry in asciiComponentColorThemes) {
    if (entry.name == name) {
      return entry.data;
    }
  }
  return null;
}

/// Returns one of the ten universal foundational skins named [name].
///
/// Treatment names are deliberately rejected: this CLI selects only the
/// ordinary neutral skin, while the example owns the Gauge Cluster treatment.
AsciiSkin? asciiComponentSkinForName(String name) {
  return switch (name) {
    'classicPlus' => AsciiSkins.classicPlus,
    'twinRail' => AsciiSkins.twinRail,
    'softSlash' => AsciiSkins.softSlash,
    'dotMatrix' => AsciiSkins.dotMatrix,
    'hashWall' => AsciiSkins.hashWall,
    'starConsole' => AsciiSkins.starConsole,
    'bracketEngine' => AsciiSkins.bracketEngine,
    'pipeLedger' => AsciiSkins.pipeLedger,
    'caretGate' => AsciiSkins.caretGate,
    'underscoreTypeform' => AsciiSkins.underscoreTypeform,
    _ => null,
  };
}

/// Builds an interactive Gauge Cluster component-treatment demonstration.
///
/// Gauge Cluster is deliberately selective: steppers and ranges receive gauge
/// chrome, while the ordinary text field remains neutral ASCII chrome instead
/// of pretending to be an instrument. One nested range overrides the outer
/// skin with [nestedSkin], showing that nearest-scope composition also applies
/// to selective component treatments.
NoctermApp buildAsciiComponentTreatmentsExample({
  AsciiSkin? skin,
  AsciiSkin? nestedSkin,
  TuiThemeData colorTheme = TuiThemeData.dark,
  SubmissionSuccessHandler<Map<String, Object?>>? onSuccess,
}) {
  final effectiveSkin = skin ?? AsciiSkins.classicPlus;
  final effectiveNestedSkin = nestedSkin ?? AsciiSkins.starConsole;
  final profile = AsciiThemeProfile(
    skin: effectiveSkin,
    componentTreatments: const [AsciiComponentTreatment.gaugeCluster],
  );
  final nestedProfile = AsciiThemeProfile(
    skin: effectiveNestedSkin,
    componentTreatments: const [AsciiComponentTreatment.gaugeCluster],
  );

  return NoctermApp(
    title: 'ASCII component treatments example',
    theme: colorTheme,
    child: AsciiThemeScope(
      profile: profile,
      child: SubmissionSession<Map<String, Object?>>(
        titleFor: (_) => 'ASCII component values submitted',
        valuesFor: (values) => values,
        builder: (submit) => SingleForm(
          title: 'Gauge Cluster treatment',
          submitLabel: 'Save levels',
          onSuccess: (values) {
            onSuccess?.call(values);
            submit(values);
            return null;
          },
          children: [
            const FormNote(
              'Gauge Cluster changes bounded steppers and ranges into instrument-like readouts.',
              label: 'Component treatment',
              maxLines: 2,
            ),
            const IntegerField(
              label: 'volume',
              minimum: 0,
              maximum: 100,
              initialValue: 50,
            ),
            const IntegerField(
              label: 'tolerance',
              initialValue: 60,
              trackWidth: 10,
            ),
            const FormNote(
              'Neutral fallback: this ordinary text editor keeps the selected skin and does not become a gauge.',
              label: 'Neutral fallback',
              maxLines: 2,
            ),
            const TextInput(
              label: 'operator note',
              initialValue: 'plain text control',
              width: 30,
            ),
            const FormNote(
              'Nested override: this range composes the same treatment with the nested skin.',
              label: 'Nested override',
              maxLines: 2,
            ),
            AsciiThemeScope(
              profile: nestedProfile,
              child: const IntegerField(
                label: 'nested gain',
                initialValue: 80,
                trackWidth: 10,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> main(List<String> args) async {
  final skinName = args.isEmpty ? 'classicPlus' : args[0];
  final colorThemeName = args.length < 2 ? 'dark' : args[1];
  final skin = asciiComponentSkinForName(skinName);
  final colorTheme = asciiComponentColorThemeForName(colorThemeName);

  if (args.length > 2 || skin == null || colorTheme == null) {
    stderr.writeln(
      'Usage: dart run example/ascii_component_treatments_example.dart '
      '[classicPlus|twinRail|softSlash|dotMatrix|hashWall|starConsole|'
      'bracketEngine|pipeLedger|caretGate|underscoreTypeform] '
      '[dark|light|nord|dracula|catppuccinMocha|gruvboxDark]',
    );
    exitCode = 64;
    return;
  }

  await runApp(
    buildAsciiComponentTreatmentsExample(skin: skin, colorTheme: colorTheme),
  );
}
