import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:noctua/themes.dart';

import 'submission_session.dart';

/// A SingleForm that provisions a fresh development environment in one
/// body: language, editor, shell, global tools, and autoupdate policy.
/// Validation is application-owned: the operator name is required, and a
/// nonempty language selection is expected before saving.
Future<void> main() async {
  await runApp(
    const NoctermApp(
      title: 'Dev environment setup example',
      theme: tokyoNight,
      child: _Example(),
    ),
  );
}

class _Example extends StatelessComponent {
  const _Example();

  @override
  Component build(BuildContext context) {
    return SubmissionSession<Map<String, Object?>>(
      titleFor: (_) => 'Environment setup saved',
      valuesFor: (values) => values,
      builder: (submit) => SingleForm(
        title: 'Development environment',
        submitLabel: 'Save setup',
        structureTheme: SingleFormStructureTheme.cardShell,
        width: SingleFormWidth.wide,
        validate: (values) {
          final name = ((values['operator name'] as String?) ?? '').trim();
          if (name.isEmpty) {
            return const ValidationFailure([
              ValidationIssue(
                label: 'operator name',
                message: 'Operator name is required.',
              ),
            ]);
          }
          if (values['primary language'] == null) {
            return const ValidationFailure([
              ValidationIssue(
                label: 'primary language',
                message: 'Choose a primary language.',
              ),
            ]);
          }
          return const ValidationSuccess();
        },
        onSuccess: submit,
        children: [
          const FormNote(
            'This setup is applied the next time the environment image is '
            'built. Tools selected under global tools are preinstalled.',
            label: 'How provisioning works',
            maxLines: 2,
          ),
          const TextInput(
            label: 'operator name',
            placeholder: 'Ada Lovelace',
            width: 32,
          ),
          Select<String>(
            label: 'primary language',
            initialValue: 'dart',
            horizontal: true,
            options: const [
              ChoiceOption(value: 'dart', label: 'Dart'),
              ChoiceOption(value: 'rust', label: 'Rust'),
              ChoiceOption(value: 'go', label: 'Go'),
              ChoiceOption(value: 'ts', label: 'TypeScript'),
            ],
          ),
          Select<String>(
            label: 'editor',
            initialValue: 'neovim',
            options: const [
              ChoiceOption(value: 'neovim', label: 'Neovim'),
              ChoiceOption(value: 'vscode', label: 'VS Code'),
              ChoiceOption(value: 'jetbrains', label: 'JetBrains'),
            ],
          ),
          Select<String>(
            label: 'shell',
            initialValue: 'zsh',
            options: const [
              ChoiceOption(value: 'bash', label: 'Bash'),
              ChoiceOption(value: 'zsh', label: 'Zsh'),
              ChoiceOption(value: 'fish', label: 'Fish'),
              ChoiceOption(value: 'pwsh', label: 'PowerShell'),
            ],
          ),
          MultiSelect<String>(
            label: 'global tools',
            initialValues: const ['docker', 'gh'],
            options: const [
              ChoiceOption(value: 'docker', label: 'Docker'),
              ChoiceOption(value: 'gh', label: 'GitHub CLI'),
              ChoiceOption(value: 'kubectl', label: 'Kubectl'),
              ChoiceOption(value: 'node', label: 'Node LTS'),
            ],
          ),
          const SwitchField(label: 'auto update on open', initialValue: true),
          const MultilineTextInput(
            label: 'notes',
            placeholder: 'Anything else to bake into the image...',
            width: 48,
            maxLines: 3,
          ),
        ],
      ),
    );
  }
}
