---
title: How to build a package manifest wizard validated with Zema
description: Connect an external Zema schema validator to a PaginatedForm submission pipeline and reveal offending fields across field sets.
---

Build a `PaginatedForm` that delegates submission validation to a `zema` schema, maps `ZemaIssue` errors onto Noctua's `ValidationIssue`, and lets the user jump from any failure on the final step straight back to the offending field on an earlier field set.

## Prerequisites

- An existing Nocterm app with `package:noctua/noctua.dart` and `package:zema/zema.dart` in your dependencies.

## Steps

### 1. Define the Zema schema keyed by field labels

Match each schema key to the corresponding Noctua field `label`:

```dart
final packageManifestSchema = z.object({
  'name': z
      .string()
      .trim()
      .refine(
        RegExp(r'^[a-z][a-z0-9_]*$').hasMatch,
        message: 'Use lowercase snake_case starting with a letter.',
        code: 'invalid_package_name',
      ),
  'version': z
      .string()
      .trim()
      .refine(
        RegExp(r'^\d+\.\d+\.\d+$').hasMatch,
        message: 'Use semantic version MAJOR.MINOR.PATCH.',
        code: 'invalid_semver',
      ),
  'homepage': z.string().trim().url(),
  'license': z.string().oneOf(const ['MIT', 'BSD-3-Clause', 'Apache-2.0']),
});
```

### 2. Map `ZemaResult` to a Noctua validation verdict

Convert every `ZemaIssue` to a `ValidationIssue`, copying the first path segment into `label` so Noctua can reveal and focus the matching field across field sets:

```dart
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
```

### 3. Attach `validateManifest` to `PaginatedForm`

`PaginatedForm` runs `validate` only when Submit is activated on the final field set; Back and Next never validate:

```dart
PaginatedForm(
  submitLabel: 'Generate manifest',
  validate: validateManifest,
  onSuccess: (values) {
    final parsed = packageManifestSchema.parse(values);
    return 'Generated ${parsed['name']} ${parsed['version']}';
  },
  fieldSets: [
    const FieldSet(
      name: 'Package',
      children: [
        TextInput(label: 'name'),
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
            ChoiceOption(value: 'MIT', label: 'MIT', initiallySelected: true),
            ChoiceOption(value: 'BSD-3-Clause', label: 'BSD-3-Clause'),
            ChoiceOption(value: 'Apache-2.0', label: 'Apache-2.0'),
          ],
        ),
      ],
    ),
  ],
)
```

## Adapting to your app

- **Optional blank strings**: If your form includes optional `TextInput` fields, normalize blank strings to `null` before passing the map to `safeParse` so `.optional()` schemas treat empty text as omitted.
- **Other schema libraries**: Replace Zema with any validator by keeping the same `ValidationSuccess` / `ValidationFailure` adapter boundary.

## See also

- [About PaginatedForm](/explanation/forms/paginated-form/)
- Verified interaction test in the repository: `test/recipes/package_manifest_zema_validation_test.dart`
