---
title: How to build a keyboard-first cluster provisioning form with generated help
description: Customize navigationChord, Vim navigation aliases, and constructor-level field explanations on a PaginatedForm.
---

Build a `PaginatedForm` that customizes the modal navigation-mode chord, enables Vim navigation aliases (`h`/`j`/`k`/`l`), and contributes application-specific meaning to the `F1` generated help surface through field-level `explanation` values.

## Prerequisites

- An existing Nocterm app with `package:noctua/noctua.dart` imported.

## Steps

### 1. Configure the navigation chord and Vim aliases

By default, Noctua enters navigation mode with `Ctrl+X`. Override `navigationChord` with a custom `FormKeyChord` (or pass `null` to disable modal navigation) and set `vimNavigation: true` to enable `h`/`j`/`k`/`l` movement in navigation mode. Every catalog field explains its own behavior, restrictions, and keys; pass a concise `explanation` to a field constructor for application-specific meaning:

```dart
PaginatedForm(
  navigationChord: const FormKeyChord.ctrl(LogicalKey.keyN),
  vimNavigation: true,
  onSuccess: (values) => 'Queued ${values['cluster name']}',
  fieldSets: const [
    FieldSet(
      name: 'Topology',
      children: [
        TextInput(
          label: 'cluster name',
          explanation: 'Lowercase letters, digits, and hyphens only.',
        ),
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
        TextInput(
          label: 'cidr block',
          initialValue: '10.0.0.0/16',
          explanation: 'Use a /16 RFC 1918 block such as 10.0.0.0/16.',
        ),
        SwitchField(label: 'private endpoint'),
      ],
    ),
  ],
)
```

### 2. Verify generated help and modal navigation behavior

- Pressing `F1` opens the modal generated help surface while the underlying form stays mounted. Generated help automatically lists the configured `navigationChord` (`Ctrl+N`), every field grouped by field set in configured order, and each field's built-in explanation and keys followed by any application `explanation`.
- When a field is focused, help opens with that field's entry near the top of the viewport; when focus is on an action, help opens at the top.
- Long help wraps to the available width and scrolls vertically while the Close action stays reachable.
- Pressing `Esc` closes help and returns to editing mode with all in-progress answers preserved.
- Pressing `Ctrl+N` enters navigation mode, where `Left`/`Right` (and `h`/`l` when `vimNavigation: true`) move between field sets instead of editing text.

## Adapting to your app

- **Same API across form types**: `SingleForm`, `PaginatedForm`, and `RotatingForm` expose the exact same `navigationChord` and `vimNavigation` parameters, and every field constructor accepts `explanation`.
- **Application-owned help is prose only**: Forms no longer accept host help sections or label-keyed hints. Field components own their help content; applications compose a concise `explanation` after the built-in component explanation.
- **Disabling modal navigation**: Pass `navigationChord: null` if your terminal host already reserves modal switching keys.

## See also

- [About PaginatedForm](/explanation/forms/paginated-form/)
- [About IntegerField](/explanation/fields/numeric/integer-field/)
- Verified interaction test in the repository: `test/recipes/cluster_provisioning_generated_help_test.dart`
