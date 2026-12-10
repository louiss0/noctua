---
title: About CompactMultiSelect
description: The conceptual role of CompactMultiSelect in Noctua.
sidebar:
  label: CompactMultiSelect
  order: 4
---

`CompactMultiSelect` is the space-conscious multiple-choice editing model. It hides an always-visible checkbox group behind a summary row, then gives the user a temporary editing session while the list is expanded.

Imagine a reviewer-selection single form. The collapsed control summarizes the current reviewers. The user expands it, experiments with several selections, and either commits that set with Enter or abandons the experiment with Escape.

## What it expresses

The answer is `List<T>?`: an ordered list of committed typed values, or `null` when unanswered. Selection order is preserved because order may be meaningful to the consuming application. A committed empty list is different from `null`: it means the user completed a selection session with nothing selected.

The expanded list uses temporary values. Those temporary toggles are not the answer until Enter commits them.

## How it behaves in a single form

The control is one focus stop in Tab traversal. Collapsed, Enter or Space expands the option list and copies the committed answer into temporary editing state. Expanded, Up and Down move the highlight, Space toggles the highlighted enabled option temporarily, and Enter commits the temporary selections and closes.

Escape cancels uncommitted changes. Tab or focus loss also cancels them before focus leaves. Ctrl+U clears the committed answer to `null` and closes the expansion. This commit-or-cancel boundary is the defining behavior of the compact multi-select. F1 exposes the control as `multi select` with its key help.

## How its features are accessed

A minimal form usage supplies the choices:

```dart
SingleForm(
  onSubmit: (values) {},
  children: [
    CompactMultiSelect<String>(
      label: 'notify',
      options: const [
        ChoiceOption(value: 'slack', label: 'Slack'),
        ChoiceOption(value: 'email', label: 'Email'),
      ],
    ),
  ],
)
```

`initialValues` seeds the committed ordered answer, while `placeholder` controls the collapsed summary shown before an answer exists:

```dart
CompactMultiSelect<String>(
  label: 'tags',
  initialValues: const ['cli'],
  placeholder: 'Pick tags…',
  options: const [
    ChoiceOption(value: 'cli', label: 'CLI'),
    ChoiceOption(value: 'tui', label: 'TUI'),
  ],
)
```

`maxSelections` caps temporary toggling and shows feedback when the cap is reached. `minSelections` is validation metadata for the application rather than an interactive guarantee:

```dart
CompactMultiSelect<String>(
  label: 'reviewers',
  minSelections: 1,
  maxSelections: 2,
  options: const [
    ChoiceOption(value: 'ada', label: 'Ada'),
    ChoiceOption(value: 'grace', label: 'Grace'),
    ChoiceOption(value: 'linus', label: 'Linus'),
  ],
)
```

Inside a `SingleForm`, focus is controller-owned and `standaloneFocused` is ignored.

## What Submit emits

Submit emits the committed ordered list, or `null` when unanswered or cleared:

```dart
// If the label is 'reviewers':
values['reviewers'] // type: List<String>? in this example
```

Temporary exploration is invisible to Submit. The form reads only the last committed list—or `null`—at the moment the submission snapshot is created.
