import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:noctua/themes.dart';

import 'submission_session.dart';

/// A SingleForm terminal theme studio. The whole form renders under a
/// bracket-engine ASCII profile while the fields collect a name, two color
/// palette picks, brightness, and an export format. Validation requires a
/// theme name and at least a base background pick.
Future<void> main() async {
  await runApp(
    const NoctermApp(
      title: 'Theme studio example',
      theme: tokyoNightMoon,
      child: _Example(),
    ),
  );
}

class _Example extends StatelessComponent {
  const _Example();

  @override
  Component build(BuildContext context) {
    return SubmissionSession<Map<String, Object?>>(
      titleFor: (_) => 'Theme exported',
      valuesFor: (values) => values,
      builder: (submit) => AsciiThemeScope(
        profile: AsciiThemePresets.bracketEngine,
        child: SingleForm(
          title: 'Terminal theme studio',
          submitLabel: 'Export theme',
          structureTheme: SingleFormStructureTheme.cardShell,
          width: SingleFormWidth.wide,
          validate: (values) {
            final name = ((values['theme name'] as String?) ?? '').trim();
            if (name.isEmpty) {
              return const ValidationFailure([
                ValidationIssue(
                  label: 'theme name',
                  message: 'Theme name is required.',
                ),
              ]);
            }
            if (values['base background'] == null) {
              return const ValidationFailure([
                ValidationIssue(
                  label: 'base background',
                  message: 'Pick a base background color.',
                ),
              ]);
            }
            return const ValidationSuccess();
          },
          onSuccess: submit,
          children: [
            const FormNote(
              'Colors below are rendered as swatch grids. Arrows move the '
              'highlight, Enter or Space commits a swatch, and the final '
              'export includes every semantic role derived from the base.',
              label: 'How palettes work',
              maxLines: 2,
            ),
            TextInput(
              label: 'theme name',
              placeholder: 'midnight-ocean',
              width: 28,
            ),
            ColorPaletteField(label: 'base background', width: 42),
            ColorPaletteField(label: 'accent color', width: 42),
            Select<String>(
              label: 'brightness',
              initialValue: 'dark',
              horizontal: true,
              options: [
                ChoiceOption(value: 'dark', label: 'Dark'),
                ChoiceOption(value: 'light', label: 'Light'),
              ],
            ),
            Select<String>(
              label: 'export format',
              initialValue: 'json',
              options: [
                ChoiceOption(value: 'json', label: 'JSON'),
                ChoiceOption(value: 'toml', label: 'TOML'),
                ChoiceOption(value: 'yaml', label: 'YAML'),
              ],
            ),
            SwitchField(label: 'include semantic roles', initialValue: true),
          ],
        ),
      ),
    );
  }
}
