---
title: How to build an incident command console with a rotating form
description: Switch between independent workflows with RotatingForm, handle RotatingFormSubmission, and apply per-field-set overrides.
---

Build a `RotatingForm` that lets an operator switch between independent named workflows (`Declare`, `Escalate`, `Resolve`) via the name strip, applies per-field-set overrides to reshape and restyle the active workflow, and dispatches on `RotatingFormSubmission`.

## Prerequisites

- An existing Nocterm app with `package:noctua/noctua.dart` and `package:noctua/themes.dart` imported.

## Steps

### 1. Define independent named field sets with per-set overrides

Each `FieldSet` in a `RotatingForm` is an independent body requiring at least one direct field component. Override `structureTheme`, `width`, `submitLabel`, or `theme` on any set that needs a distinct visual treatment:

```dart
final fieldSets = [
  FieldSet(
    name: 'Declare',
    children: [
      const TextInput(label: 'incident title'),
      Select<String>(
        label: 'severity',
        options: const [
          ChoiceOption(value: 'sev2', label: 'SEV-2', initiallySelected: true),
          ChoiceOption(value: 'sev1', label: 'SEV-1'),
        ],
      ),
    ],
  ),
  const FieldSet(
    name: 'Escalate',
    structureTheme: RotatingFormStructureTheme.inverseBands,
    width: RotatingFormWidth.wide,
    submitLabel: 'Notify on-call',
    theme: rosePine,
    children: [
      TextInput(label: 'service'),
      TextInput(label: 'reason'),
    ],
  ),
  const FieldSet(
    name: 'Resolve',
    submitLabel: 'Close incident',
    children: [
      TextInput(label: 'summary'),
    ],
  ),
];
```

### 2. Handle `RotatingFormSubmission` and `onFormChanged`

Wire `RotatingForm` inside a `NoctermApp`. `onSuccess` receives a `RotatingFormSubmission` carrying `formName`, `formIndex`, and the active field set's `values` map only. Use `onFormChanged` to observe committed switches:

```dart
NoctermApp(
  title: 'Incident command',
  theme: tokyoNight,
  child: RotatingForm(
    structureTheme: RotatingFormStructureTheme.cardShell,
    width: RotatingFormWidth.full,
    submitLabel: 'Record incident',
    onFormChanged: (change) {
      // Fires after each committed switch (never for the initial field set).
    },
    onSuccess: (submission) {
      return switch (submission.formName) {
        'Declare' => 'Declared ${submission.values['incident title']}',
        'Escalate' => 'Escalated ${submission.values['service']}',
        'Resolve' => 'Resolved: ${submission.values['summary']}',
        _ => null,
      };
    },
    fieldSets: fieldSets,
  ),
)
```

### 3. Rely on destructive switching semantics

- Focus starts on the first field of the active field set; `Shift+Tab` moves back into the name strip's name actions.
- Committing a switch unmounts the outgoing field set and discards its state, so returning to `Declare` later starts clean with its initial values.
- `FieldSet(theme: rosePine)` applies only to the `Escalate` body; the surrounding shell and name strip keep the outer `tokyoNight` ambient color theme.

## Adapting to your app

- **Starting on a non-zero workflow**: Pass `initialIndex` when launching directly into `Escalate` or `Resolve`.
- **Retaining state across steps**: If answers must survive switching and submit together as one map, use `PaginatedForm` instead of `RotatingForm`.

## See also

- [About RotatingForm](/explanation/forms/rotating-form/)
- Verified interaction test in the repository: `test/recipes/incident_command_rotating_form_test.dart`
