import 'dart:io';

import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';

import 'submission_session.dart';

/// The ambient color themes offered by the example's second CLI argument.
///
/// Color remains independent of ASCII glyph selection: the ASCII profile owns
/// punctuation and frames while this ambient [TuiThemeData] owns every color.
const asciiFormColorThemes = <({String name, TuiThemeData data})>[
  (name: 'dark', data: TuiThemeData.dark),
  (name: 'light', data: TuiThemeData.light),
  (name: 'nord', data: TuiThemeData.nord),
  (name: 'dracula', data: TuiThemeData.dracula),
  (name: 'catppuccinMocha', data: TuiThemeData.catppuccinMocha),
  (name: 'gruvboxDark', data: TuiThemeData.gruvboxDark),
];

/// Returns the ambient color theme named [name], or null when it is unknown.
TuiThemeData? asciiFormColorThemeForName(String name) {
  for (final entry in asciiFormColorThemes) {
    if (entry.name == name) {
      return entry.data;
    }
  }
  return null;
}

/// Returns one of the ten universal foundational skins named [name].
AsciiSkin? asciiFormSkinForName(String name) {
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

/// Builds an interactive form demonstrating a universal foundational skin.
///
/// The outer [AsciiThemeScope] skins the whole form with [skin]. The final
/// text field is deliberately wrapped in a nearer scope using [nestedSkin],
/// demonstrating nearest-scope override without changing focus, keys, answer
/// types, submission labels, or submission ordering.
NoctermApp buildAsciiFormExample({
  AsciiSkin? skin,
  AsciiSkin? nestedSkin,
  TuiThemeData colorTheme = TuiThemeData.dark,
  SubmissionSuccessHandler<Map<String, Object?>>? onSuccess,
}) {
  final effectiveSkin = skin ?? AsciiSkins.classicPlus;
  final effectiveNestedSkin = nestedSkin ?? AsciiSkins.caretGate;
  return NoctermApp(
    title: 'ASCII foundational form example',
    theme: colorTheme,
    child: AsciiThemeScope(
      profile: AsciiThemeProfile(skin: effectiveSkin),
      child: SubmissionSession<Map<String, Object?>>(
        titleFor: (_) => 'ASCII form submitted',
        valuesFor: (values) => values,
        builder: (submit) => SingleForm(
          title: 'Universal ASCII skin',
          submitLabel: 'Save profile',
          onSuccess: (values) {
            onSuccess?.call(values);
            submit(values);
            return null;
          },
          children: [
            const FormNote(
              'The outer scope skins every ordinary control. The last field uses a nearer scope, so only that subtree changes glyphs.',
              label: 'Scope composition',
              maxLines: 2,
            ),
            const TextInput(
              label: 'operator name',
              placeholder: 'Ada Lovelace',
              width: 28,
            ),
            Select<String>(
              label: 'contact channel',
              initialValue: 'email',
              horizontal: true,
              options: const [
                ChoiceOption(value: 'email', label: 'Email'),
                ChoiceOption(value: 'ticket', label: 'Ticket'),
                ChoiceOption(value: 'none', label: 'None'),
              ],
            ),
            const CheckboxField(label: 'status beacon', initialValue: true),
            const FormNote(
              'Nested override: this editor is wrapped in a nearer AsciiThemeScope.',
              label: 'Nested override',
              maxLines: 2,
            ),
            AsciiThemeScope(
              profile: AsciiThemeProfile(skin: effectiveNestedSkin),
              child: const TextInput(
                label: 'nested note',
                initialValue: 'local override',
                width: 28,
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
  final skin = asciiFormSkinForName(skinName);
  final colorTheme = asciiFormColorThemeForName(colorThemeName);

  if (args.length > 2 || skin == null || colorTheme == null) {
    stderr.writeln(
      'Usage: dart run example/ascii_form_example.dart '
      '[classicPlus|twinRail|softSlash|dotMatrix|hashWall|starConsole|'
      'bracketEngine|pipeLedger|caretGate|underscoreTypeform] '
      '[dark|light|nord|dracula|catppuccinMocha|gruvboxDark]',
    );
    exitCode = 64;
    return;
  }

  await runApp(buildAsciiFormExample(skin: skin, colorTheme: colorTheme));
}
