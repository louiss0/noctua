import 'package:nocterm/nocterm.dart' hide isEmpty, isNotEmpty;
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';
import 'package:zema/zema.dart';

final packageManifestSchema = z.object({
  'name': z.string().trim().refine(
    RegExp(r'^[a-z][a-z0-9_]*$').hasMatch,
    message: 'Use lowercase snake_case starting with a letter.',
    code: 'invalid_package_name',
  ),
  'version': z.string().trim().refine(
    RegExp(r'^\d+\.\d+\.\d+$').hasMatch,
    message: 'Use semantic version MAJOR.MINOR.PATCH.',
    code: 'invalid_semver',
  ),
  'homepage': z.string().trim().url(),
  'license': z.string().oneOf(const ['MIT', 'BSD-3-Clause', 'Apache-2.0']),
});

ValidationResult validateManifest(Map<String, Object?> values) {
  final result = packageManifestSchema.safeParse(values);
  if (result.isSuccess) {
    return const ValidationSuccess();
  }
  return ValidationFailure([
    for (final issue in result.errors)
      ValidationIssue(
        label: issue.path.isEmpty ? null : '${issue.path.first}',
        path: [for (final segment in issue.path) '$segment'],
        code: issue.code,
        message: issue.message,
      ),
  ]);
}

void main() {
  test('package manifest wizard maps Zema issues onto ValidationIssue and jumps across field sets', () async {
    await testNocterm('package manifest zema validation', (tester) async {
      Map<String, Object?>? saved;

      await tester.pumpComponent(
        PaginatedForm(
          submitLabel: 'Generate manifest',
          validate: validateManifest,
          onSuccess: (values) {
            saved = values;
            return 'Generated ${values['name']} ${values['version']}';
          },
          fieldSets: [
            const FieldSet(
              name: 'Package',
              children: [
                TextInput(label: 'name', initialValue: 'Bad-Name'),
                TextInput(label: 'version', initialValue: '1.0.0'),
              ],
            ),
            FieldSet(
              name: 'Repository',
              children: [
                const TextInput(
                  label: 'homepage',
                  initialValue: 'https://example.dev/pkg',
                ),
                Select<String>(
                  label: 'license',
                  options: const [
                    ChoiceOption(
                      value: 'MIT',
                      label: 'MIT',
                      initiallySelected: true,
                    ),
                    ChoiceOption(value: 'BSD-3-Clause', label: 'BSD-3-Clause'),
                    ChoiceOption(value: 'Apache-2.0', label: 'Apache-2.0'),
                  ],
                ),
              ],
            ),
          ],
        ),
      );

      // Move to Repository field set and activate Generate manifest.
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendEnter();
      await tester.pump();

      await tester.sendTab();
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendEnter();
      await tester.pump();

      expect(saved, isNull);
      expect(
        tester.terminalState.containsText(
          'Use lowercase snake_case starting with a letter.',
        ),
        isTrue,
      );

      // Tab to the validation issue action and jump back to `name` on Package.
      await tester.sendTab();
      await tester.sendEnter();
      await tester.pump();

      // Clear the invalid name ("Bad-Name") and type a valid snake_case package name.
      for (var i = 0; i < 8; i++) {
        await tester.sendKeyEvent(
          const KeyboardEvent(logicalKey: LogicalKey.backspace),
        );
      }
      await tester.enterText('noctua_cli');
      await tester.pump();

      // Return to Repository and submit.
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendEnter();
      await tester.pump();

      await tester.sendTab();
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendEnter();
      await tester.pump();

      expect(saved, isNotNull);
      expect(saved!['name'], 'noctua_cli');
      expect(saved!['version'], '1.0.0');
      expect(saved!['homepage'], 'https://example.dev/pkg');
      expect(saved!['license'], 'MIT');
      expect(
        tester.terminalState.containsText('Generated noctua_cli 1.0.0'),
        isTrue,
      );
    }, size: const Size(90, 26));
  });
}
