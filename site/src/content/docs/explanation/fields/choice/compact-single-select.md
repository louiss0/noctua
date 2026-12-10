---
title: About CompactSingleSelect
description: The conceptual role of CompactSingleSelect in Noctua.
sidebar:
  label: CompactSingleSelect
  order: 2
---

`CompactSingleSelect` is the space-conscious single-choice editing model. It keeps the closed-set promise of a radio list while hiding the possibilities until the user asks to inspect them.

Imagine a license-selection single form. The collapsed control shows `Select…` beside `license`. The user opens it, scans the options, and either commits one or closes the list without disturbing the previous answer.

## What it expresses

The answer is one typed option value or `null`. As with `RadioList`, option labels are presentation while option values are application data. The compact form adds an important distinction between the committed answer and temporary highlight movement: moving through the expanded list does not by itself change the answer.

The placeholder is only empty-state presentation. It is not submitted as a value.

## How it behaves in a single form

The compact select is one focus stop in the form's Tab and Shift+Tab traversal. Collapsed, Enter or Space expands the option list. Expanded, Up and Down move the highlight; Enter or Space chooses the highlighted enabled option and collapses the list.

Escape closes the list without changing the committed answer. Tab or focus loss also discards the expansion rather than treating it as a selection. Ctrl+U clears the answer to `null` and closes the list. F1 identifies the control as `single select` and exposes these interactions through generated help.

## How its features are accessed

A minimal usage supplies the closed set:

```dart
SingleForm(
  onSubmit: (values) {},
  children: [
    CompactSingleSelect<String>(
      label: 'license',
      options: const [
        ChoiceOption(value: 'mit', label: 'MIT'),
        ChoiceOption(value: 'apache', label: 'Apache-2.0'),
      ],
    ),
  ],
)
```

`initialValue` seeds the committed answer, while `placeholder` controls the collapsed empty-state prompt:

```dart
CompactSingleSelect<String>(
  label: 'severity',
  initialValue: 'sev2',
  placeholder: 'Choose severity…',
  options: const [
    ChoiceOption(value: 'sev1', label: 'SEV1 - critical'),
    ChoiceOption(value: 'sev2', label: 'SEV2 - major'),
  ],
)
```

Option descriptions and disabled state remain available even though the list is hidden until expansion:

```dart
CompactSingleSelect<String>(
  label: 'support tier',
  options: const [
    ChoiceOption(value: 'community', label: 'Community'),
    ChoiceOption(
      value: 'enterprise',
      label: 'Enterprise',
      description: 'Requires a contract',
    ),
    ChoiceOption(value: 'legacy', label: 'Legacy', disabled: true),
  ],
)
```

Inside a `SingleForm`, `standaloneFocused` is ignored because the controller owns focus.

## What Submit emits

Submit emits the committed typed value as `T`, or `null` when no selection has been committed:

```dart
// If the label is 'license' and MIT was selected:
values['license'] // 'mit', type: String in this example
```

Uncommitted exploration never appears in the submission map. Only the last committed selection—or `null` after Ctrl+U—is read by the form.
