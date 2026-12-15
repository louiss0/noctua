---
title: How to build a themed workspace switcher with per-workflow color and layout overrides
description: Combine a certified ambient color theme with per-field-set body themes, structural themes, width states, and form layouts in RotatingForm.
---

Build a `RotatingForm` styled with a certified ambient color theme from `package:noctua/themes.dart` while overriding body color theme, structural theme, width state, and `FormLayout` on individual field sets.

## Prerequisites

- An existing Nocterm app with `package:noctua/noctua.dart` and `package:noctua/themes.dart` imported.

## Steps

### 1. Supply the outer ambient color theme on `NoctermApp`

Noctua forms carry no color configuration of their own. Pass a certified ambient color theme constant directly to `NoctermApp(theme:)`:

```dart
NoctermApp(
  title: 'Workspace switcher',
  theme: tokyoNight,
  child: RotatingForm(
    structureTheme: RotatingFormStructureTheme.cardShell,
    width: RotatingFormWidth.wide,
    layout: const FormLayout(
      padding: EdgeInsets.symmetric(horizontal: 2, vertical: 1),
      spacing: 1,
    ),
    onSuccess: (submission) => 'Applied ${submission.formName}',
    fieldSets: [
      const FieldSet(
        name: 'Workspace',
        layout: FormLayout(
          padding: EdgeInsets.symmetric(horizontal: 3, vertical: 1),
          spacing: 2,
          actionAlignment: MainAxisAlignment.end,
        ),
        children: [
          TextInput(label: 'workspace name', initialValue: 'core'),
          SwitchField(label: 'auto sync', initialValue: true),
        ],
      ),
      FieldSet(
        name: 'Danger Zone',
        theme: rosePine,
        structureTheme: RotatingFormStructureTheme.modalFrame,
        width: RotatingFormWidth.compact,
        submitLabel: 'Reset workspace',
        children: [
          const TextInput(label: 'confirm slug'),
          ConfirmField(label: 'wipe cache', initialValue: 'yes'),
        ],
      ),
    ],
  ),
)
```

### 2. Understand what each layer controls

- **Ambient color theme** (`tokyoNight`, `rosePine`): decides every semantic color role. Setting `FieldSet(theme: rosePine)` applies `rosePine` only to the `Danger Zone` body; the surrounding form shell and name strip stay on `tokyoNight`.
- **Structural theme** (`cardShell`, `modalFrame`): decides where headers, dividers, body, and actions sit, without setting colors.
- **Width state** (`compact`, `wide`, `full`): sets the horizontal extent (60%, 80%, or 100% of available width).
- **Form layout** (`FormLayout`): controls body padding, child spacing, alignment, and action alignment.

## Adapting to your app

- **Paginated forms**: `FieldSet` supports the same overrides inside `PaginatedForm` (using `PaginatedFormStructureTheme` values), except `FormLayout.actionAlignment` is ignored per-set so Back/Next/Submit never jump between steps.
- **Choosing certified themes**: Pick any dark or light constant directly from `package:noctua/themes.dart`; there is no runtime registry.

## See also

- [About RotatingForm](/explanation/forms/rotating-form/)
- Verified interaction test in the repository: `test/recipes/workspace_switcher_theming_layout_test.dart`
