---
title: How to build a keyboard-first cluster provisioning form with generated help
description: Customize navigationChord, Vim navigation aliases, host help sections, and per-field help hints on a PaginatedForm.
---

Build a `PaginatedForm` that customizes the modal navigation-mode chord, enables Vim navigation aliases (`h`/`j`/`k`/`l`), and enriches the `F1` generated help surface with leading/trailing host sections and per-field hints.

## Prerequisites

- An existing Nocterm app with `package:noctua/noctua.dart` imported.

## Steps

### 1. Configure the navigation chord and Vim aliases

By default, Noctua enters navigation mode with `Ctrl+X`. Override `navigationChord` with a custom `FormKeyChord` (or pass `null` to disable modal navigation) and set `vimNavigation: true` to enable `h`/`j`/`k`/`l` movement in navigation mode:

```dart
PaginatedForm(
  navigationChord: const FormKeyChord.ctrl(LogicalKey.keyN),
  vimNavigation: true,
  leadingHelpSections: const [
    FormHelpSection(
      title: 'Provisioning rules',
      lines: ['Cluster names must be unique per region.'],
    ),
  ],
  trailingHelpSections: const [
    FormHelpSection(
      title: 'Support',
      lines: ['Contact #platform-infra for quota increases.'],
    ),
  ],
  fieldHelpHints: const {
    'cluster name': ['Lowercase letters, digits, and hyphens only.'],
    'cidr block': ['Use a /16 RFC 1918 block such as 10.20.0.0/16.'],
  },
  onSuccess: (values) => 'Queued ${values['cluster name']}',
  fieldSets: const [
    FieldSet(
      name: 'Topology',
      children: [
        TextInput(label: 'cluster name'),
        IntegerField(
          label: 'node count',
          initialValue: 3,
          minimum: 1,
          maximum: 12,
        ),
      ],
    ),
    FieldSet(
      name: 'Networking',
      children: [
        TextInput(label: 'cidr block', initialValue: '10.0.0.0/16'),
        SwitchField(label: 'private endpoint'),
      ],
    ),
  ],
)
```

### 2. Verify generated help and modal navigation behavior

- Pressing `F1` opens the modal generated help surface while the underlying form stays mounted. Generated help automatically lists the configured `navigationChord` (`Ctrl+N`), every field grouped by field set, control-specific key help, and your `leadingHelpSections`, `fieldHelpHints`, and `trailingHelpSections`.
- Pressing `Esc` closes help and returns to editing mode with all in-progress answers preserved.
- Pressing `Ctrl+N` enters navigation mode, where `Left`/`Right` (and `h`/`l` when `vimNavigation: true`) move between field sets instead of editing text.

## Adapting to your app

- **Same API across form types**: `SingleForm`, `PaginatedForm`, and `RotatingForm` expose the exact same `navigationChord`, `vimNavigation`, `leadingHelpSections`, `trailingHelpSections`, and `fieldHelpHints` parameters.
- **Disabling modal navigation**: Pass `navigationChord: null` if your terminal host already reserves modal switching keys.

## See also

- [About PaginatedForm](/explanation/forms/paginated-form/)
- [About IntegerField](/explanation/fields/numeric/integer-field/)
- Verified interaction test in the repository: `test/recipes/cluster_provisioning_generated_help_test.dart`
