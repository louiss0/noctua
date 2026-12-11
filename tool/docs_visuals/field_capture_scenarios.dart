import 'package:image/image.dart' as img;
import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:noctua/themes.dart' as certified;

import 'terminal_renderer.dart';

/// The certified ambient color theme used for every field introduction image,
/// matching the single-form behavior capture.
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
  });

  /// Output PNG file name, shared with the documentation slug.
  final String fileName;

  /// Builds the standalone field shown by the image.
  final Component Function() buildField;

  /// Input steps that leave the field in the state shown by the image.
  final List<FieldStep> steps;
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
    buildField: () => const TextInput(
      label: 'project name',
      placeholder: 'lowercase package name',
      width: 34,
    ),
    steps: const [TypeStep('noctua')],
  ),
  FieldScenario(
    fileName: 'multiline-text-input.png',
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
    buildField: () => const PasswordInput(label: 'api token', width: 24),
    steps: const [TypeStep('s3cret-token')],
  ),
  FieldScenario(
    fileName: 'suggested-text-input.png',
    buildField: () => const SuggestedTextInput(
      label: 'region',
      placeholder: 'Start typing a region',
      width: 34,
      suggestions: [
        TextSuggestion(label: 'US East', value: 'us-east-1'),
        TextSuggestion(label: 'US West', value: 'us-west-1'),
        TextSuggestion(label: 'EU West', value: 'eu-west-1'),
      ],
    ),
    steps: const [TypeStep('us'), _down],
  ),

  // Boolean family.
  FieldScenario(
    fileName: 'checkbox-field.png',
    buildField: () => const CheckboxField(label: 'publish release notes'),
    steps: const [_space],
  ),
  FieldScenario(
    fileName: 'switch-field.png',
    buildField: () => const SwitchField(label: 'enabled'),
    steps: const [_space],
  ),
  FieldScenario(
    fileName: 'yes-no-field.png',
    buildField: () => const YesNoField(label: 'proceed with deletion'),
    steps: const [TypeStep('y')],
  ),

  // Choice family.
  FieldScenario(
    fileName: 'radio-list.png',
    buildField: () => RadioList<String>(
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
    fileName: 'checkbox-group.png',
    buildField: () => CheckboxGroup<String>(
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
    buildField: () =>
        const IntegerInput(label: 'port', placeholder: 'e.g. 8080', width: 12),
    steps: const [TypeStep('8080')],
  ),
  FieldScenario(
    fileName: 'decimal-input.png',
    buildField: () =>
        const DecimalInput(label: 'ratio', placeholder: 'e.g. 0.75', width: 12),
    steps: const [TypeStep('0.75')],
  ),
  FieldScenario(
    fileName: 'integer-field.png',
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
    buildField: () => const DateField(label: 'start date'),
    steps: const [TypeStep('20260615')],
  ),
  FieldScenario(
    fileName: 'time-field.png',
    buildField: () => const TimeField(label: 'backup time'),
    steps: const [TypeStep('0230')],
  ),

  // File family.
  FieldScenario(
    fileName: 'single-file-picker-field.png',
    buildField: () => const SingleFilePickerField(
      label: 'input file',
      startDirectory: pickerFixtureDirectory,
      width: 56,
    ),
    steps: const [_down, _enter],
  ),
  FieldScenario(
    fileName: 'multi-file-picker-field.png',
    buildField: () => const MultiFilePickerField(
      label: 'input files',
      startDirectory: pickerFixtureDirectory,
      width: 56,
    ),
    steps: const [_down, _space, _down, _space],
  ),

  // Color family.
  FieldScenario(
    fileName: 'color-input.png',
    buildField: () => const ColorInput(label: 'accent color'),
    steps: const [TypeStep('663399')],
  ),
  FieldScenario(
    fileName: 'color-palette-field.png',
    buildField: () => const ColorPaletteField(
      label: 'status color',
      swatches: [
        ColorSwatch('ok', RgbColor(0, 160, 80)),
        ColorSwatch('warn', RgbColor(220, 160, 0)),
        ColorSwatch('error', RgbColor(210, 50, 50)),
        ColorSwatch('info', RgbColor(40, 120, 220)),
      ],
      columns: 2,
      width: 40,
    ),
    steps: const [_right, _enter],
  ),
];

/// Runs one standalone field scenario and renders the resulting still state.
Future<img.Image> renderFieldScenario(FieldScenario scenario) async {
  final tester = await NoctermTester.create(size: const Size(72, 18));
  try {
    await tester.pumpComponent(
      TuiTheme(data: fieldCaptureTheme, child: scenario.buildField()),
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
      theme: fieldCaptureTheme,
      crop: crop,
    );
  } finally {
    tester.dispose();
  }
}
