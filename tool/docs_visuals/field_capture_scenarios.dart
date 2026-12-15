import 'package:image/image.dart' as img;
import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:noctua/themes.dart' as certified;

import 'terminal_renderer.dart';

/// The default certified ambient color theme used when a scenario does not
/// specify one.
const fieldCaptureTheme = certified.tokyoNight;

/// One step in a field interaction script.
sealed class FieldStep {
  const FieldStep();
}

/// Types text as part of the interaction script.
final class TypeStep extends FieldStep {
  const TypeStep(this.text);

  final String text;
}

/// Presses one key as part of the interaction script.
final class KeyStep extends FieldStep {
  const KeyStep(this.logicalKey, {this.modifiers = const ModifierKeys()});

  final LogicalKey logicalKey;
  final ModifierKeys modifiers;
}

/// A complete introduction image definition for one field component.
final class FieldScenario {
  const FieldScenario({
    required this.fileName,
    required this.buildField,
    required this.steps,
    this.theme = fieldCaptureTheme,
  });

  /// Output PNG file name, shared with the documentation slug.
  final String fileName;

  /// Builds the standalone field shown by the image.
  final Component Function() buildField;

  /// Input steps that leave the field in the state shown by the image.
  final List<FieldStep> steps;

  /// The certified ambient color theme used to render this field.
  final TuiThemeData theme;
}

const _down = KeyStep(LogicalKey.arrowDown);
const _up = KeyStep(LogicalKey.arrowUp);
const _right = KeyStep(LogicalKey.arrowRight);
const _enter = KeyStep(LogicalKey.enter);
const _space = KeyStep(LogicalKey.space);

/// The deterministic filesystem fixture root used by picker images.
const pickerFixtureDirectory = 'tool/docs_visuals/picker_fixture/';

/// Every field introduction image, keyed to the documentation slug.
final fieldScenarios = <FieldScenario>[
  // Text family.
  FieldScenario(
    fileName: 'text-input.png',
    theme: certified.tokyoNight,
    buildField: () => const TextInput(
      label: 'project name',
      placeholder: 'lowercase package name',
      width: 34,
      suggestions: [
        TextSuggestion(label: 'noctua'),
        TextSuggestion(label: 'nocterm'),
      ],
    ),
    steps: const [TypeStep('noc'), _down],
  ),
  FieldScenario(
    fileName: 'multiline-text-input.png',
    theme: certified.flexokiDark,
    buildField: () => const MultilineTextInput(
      label: 'release notes',
      placeholder: 'Describe what changed...',
      width: 40,
    ),
    steps: const [
      TypeStep('Added terminal forms'),
      KeyStep(LogicalKey.enter),
      TypeStep('Improved keyboard help'),
    ],
  ),
  FieldScenario(
    fileName: 'password-input.png',
    theme: certified.oxocarbon,
    buildField: () => const PasswordInput(label: 'api token', width: 24),
    steps: const [TypeStep('s3cret-token')],
  ),
  // Boolean family.
  FieldScenario(
    fileName: 'checkbox-field.png',
    theme: certified.rosePine,
    buildField: () => const CheckboxField(label: 'publish release notes'),
    steps: const [_space],
  ),
  FieldScenario(
    fileName: 'switch-field.png',
    theme: certified.everforestDarkHard,
    buildField: () => const SwitchField(label: 'enabled'),
    steps: const [_space],
  ),
  FieldScenario(
    fileName: 'confirm-field.png',
    theme: certified.catppuccinMacchiato,
    buildField: () => ConfirmField(
      label: 'proceed with deletion',
      affirmativeWord: 'delete',
      negativeWord: 'keep',
    ),
    steps: const [TypeStep('d')],
  ),

  // Choice family.
  FieldScenario(
    fileName: 'select.png',
    theme: certified.nightfox,
    buildField: () => Select<String>(
      label: 'environment',
      options: const [
        ChoiceOption(value: 'dev', label: 'Development'),
        ChoiceOption(value: 'staging', label: 'Staging'),
        ChoiceOption(value: 'prod', label: 'Production'),
      ],
    ),
    steps: const [_down, _enter],
  ),
  FieldScenario(
    fileName: 'multi-select.png',
    theme: certified.gruvboxMaterialDark,
    buildField: () => MultiSelect<String>(
      label: 'channels',
      options: const [
        ChoiceOption(value: 'email', label: 'Email'),
        ChoiceOption(value: 'slack', label: 'Slack'),
        ChoiceOption(value: 'webhook', label: 'Webhook'),
      ],
    ),
    steps: const [_space, _down, _space],
  ),

  // Numeric family.
  FieldScenario(
    fileName: 'integer-input.png',
    theme: certified.catppuccinLatte,
    buildField: () =>
        const IntegerInput(label: 'port', placeholder: 'e.g. 8080', width: 12),
    steps: const [TypeStep('8080')],
  ),
  FieldScenario(
    fileName: 'decimal-input.png',
    theme: certified.rosePineDawn,
    buildField: () =>
        const DecimalInput(label: 'ratio', placeholder: 'e.g. 0.75', width: 12),
    steps: const [TypeStep('0.75')],
  ),
  FieldScenario(
    fileName: 'integer-field.png',
    theme: certified.sonokai,
    buildField: () => const IntegerField(
      label: 'batch size',
      initialValue: 100,
      step: 5,
      pageStep: 25,
    ),
    steps: const [_up, KeyStep(LogicalKey.pageUp)],
  ),
  FieldScenario(
    fileName: 'decimal-field.png',
    theme: certified.poimandres,
    buildField: () => const DecimalField(
      label: 'confidence',
      minimum: 0,
      maximum: 1,
      initialValue: 0.5,
      step: 0.1,
      trackWidth: 24,
    ),
    steps: const [_right, _right],
  ),

  // Date and time family.
  FieldScenario(
    fileName: 'date-field.png',
    theme: certified.gruvboxLight,
    buildField: () => const DateField(label: 'start date'),
    steps: const [TypeStep('20260615')],
  ),
  FieldScenario(
    fileName: 'time-field.png',
    theme: certified.duskfox,
    buildField: () => const TimeField(label: 'backup time'),
    steps: const [TypeStep('0230')],
  ),

  // File family.
  FieldScenario(
    fileName: 'single-file-picker-field.png',
    theme: certified.materialOcean,
    buildField: () => const SingleFilePickerField(
      label: 'input file',
      startDirectory: pickerFixtureDirectory,
      selectionKind: FileSelectionKind.file,
      width: 56,
    ),
    steps: const [_down, _enter, _enter],
  ),
  FieldScenario(
    fileName: 'multi-file-picker-field.png',
    theme: certified.tokyoNightMoon,
    buildField: () => const MultiFilePickerField(
      label: 'input files',
      startDirectory: pickerFixtureDirectory,
      selectionKind: FileSelectionKind.file,
      width: 56,
    ),
    steps: const [_down, _down, _space, _down, _down, _space],
  ),

  // Color family.
  FieldScenario(
    fileName: 'color-input.png',
    theme: certified.horizon,
    buildField: () => const ColorInput(label: 'accent color'),
    steps: const [TypeStep('663399')],
  ),
  FieldScenario(
    fileName: 'color-palette-field.png',
    theme: certified.selenizedLight,
    buildField: () => const ColorPaletteField(
      label: 'status color',
      swatches: [
        ColorSwatch('ok', RgbColor(0, 160, 80)),
        ColorSwatch('warn', RgbColor(220, 160, 0)),
        ColorSwatch('error', RgbColor(210, 50, 50)),
        ColorSwatch('info', RgbColor(40, 120, 220)),
      ],
      columns: 2,
      width: 48,
    ),
    steps: const [_right, _enter],
  ),
];

/// Runs one standalone field scenario and renders the resulting still state.
Future<img.Image> renderFieldScenario(FieldScenario scenario) async {
  final tester = await NoctermTester.create(size: const Size(72, 18));
  try {
    await tester.pumpComponent(
      TuiTheme(data: scenario.theme, child: scenario.buildField()),
    );

    for (final step in scenario.steps) {
      switch (step) {
        case TypeStep(:final text):
          await tester.enterText(text);
        case KeyStep(:final logicalKey, :final modifiers):
          await tester.sendKeyEvent(
            KeyboardEvent(logicalKey: logicalKey, modifiers: modifiers),
          );
      }
    }

    final state = tester.terminalState;
    final crop = TerminalCrop(
      left: 0,
      top: 0,
      width: state.size.width.toInt(),
      height: state.size.height.toInt(),
    );
    return const TerminalRenderer().render(
      state,
      theme: scenario.theme,
      crop: crop,
    );
  } finally {
    tester.dispose();
  }
}
