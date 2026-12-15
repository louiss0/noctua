---
title: How to build a legacy-terminal diagnostics form in strict ASCII
description: Compose an AsciiThemeProfile with an ASCII skin, component treatments, a shell treatment, and a nested AsciiThemeScope override.
---

Build a `PaginatedForm` that renders exclusively printable ASCII characters by composing an `AsciiThemeProfile` (ASCII skin + selective component treatments + shell treatment) inside an `AsciiThemeScope`, with a nested scope overriding a single field.

## Prerequisites

- An existing Nocterm app with `package:noctua/noctua.dart` imported.

## Steps

### 1. Compose an `AsciiThemeProfile`

Combine one `AsciiSkin`, any non-overlapping `AsciiComponentTreatment` values, and at most one `AsciiShellTreatment`:

```dart
final diagnosticsProfile = AsciiThemeProfile(
  skin: AsciiSkins.classicPlus,
  componentTreatments: const [
    AsciiComponentTreatment.gaugeCluster,
    AsciiComponentTreatment.cockpitChecklist,
  ],
  shellTreatment: AsciiShellTreatment.stepRail,
);
```

### 2. Wrap the form in `AsciiThemeScope` and apply a nested override

Wrap the `PaginatedForm` in an outer `AsciiThemeScope`. To give one field a different ASCII skin or treatment, wrap that child in a nearer `AsciiThemeScope` — the nearest scope always wins for its subtree:

```dart
AsciiThemeScope(
  profile: diagnosticsProfile,
  child: PaginatedForm(
    structureTheme: PaginatedFormStructureTheme.cardShell,
    onSuccess: (values) {
      return 'Captured diagnostics for ${values['host']}';
    },
    fieldSets: [
      FieldSet(
        name: 'Targets',
        children: [
          const TextInput(label: 'host', initialValue: 'node-01'),
          const IntegerField(
            label: 'sample rate',
            initialValue: 5,
            minimum: 1,
            maximum: 10,
          ),
          AsciiThemeScope(
            profile: AsciiThemePresets.twinRail,
            child: const CheckboxField(
              label: 'include heap',
              initialValue: true,
            ),
          ),
        ],
      ),
      FieldSet(
        name: 'Confirm',
        children: [
          ConfirmField(label: 'collect dump', initialValue: 'yes'),
        ],
      ),
    ],
  ),
)
```

### 3. Keep colors, arrangement, and submission semantics separate

- ASCII theming changes only Noctua-owned glyphs and selective chrome; colors still come from the ambient color theme (`TuiThemeData`), and arrangement still comes from `structureTheme`.
- Components without a strong fit for a selective treatment (such as `TextInput`) automatically use neutral ASCII fallback from the profile's `AsciiSkin`.
- Field state, focus order, key handling, and the label-keyed submission map remain identical to Unicode compatibility mode.

## Adapting to your app

- **Avoiding anatomy overlap**: `AsciiThemeProfile` rejects duplicate component treatments or treatments that own the same visual anatomy (for example, `radioDial` and `cockpitChecklist` both own `confirmControl`).
- **Ready-made presets**: Use `AsciiThemePresets.classicPlus` or `AsciiThemePresets.stepRail` when you do not need custom composition.

## See also

- [About PaginatedForm](/explanation/forms/paginated-form/)
- Verified interaction test in the repository: `test/recipes/legacy_diagnostics_strict_ascii_test.dart`
