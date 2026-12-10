---
title: About CheckboxGroup
description: The conceptual role of CheckboxGroup in Noctua.
sidebar:
  label: CheckboxGroup
  order: 3
---

`CheckboxGroup` is the always-visible multiple-choice editing model. It is for answers in which several independent options may be true at once and comparing those options side by side helps the user understand the set being built.

Imagine a notification single form. The user focuses `channels`, sees Email, Slack, and Webhook, and turns several of them on. The group expresses a collection of selections rather than one mutually exclusive choice.

## What it expresses

The answer is `List<T>?`. `null` means the control has not been meaningfully answered or has been cleared. A list means selection has occurred; selected values preserve the order in which the user selected them. An empty list is meaningful as an explicit answer after the user has interacted, so it is distinct from `null`.

The visible option label is not the submitted value. `ChoiceOption.value` is the typed application value, while labels, descriptions, disabled state, and initial selection shape presentation and interaction.

## How it behaves in a single form

The group is one focus stop in Tab traversal. In the default vertical arrangement, Up and Down move the highlight without changing selections. Enter or Space toggles the highlighted enabled option. Ctrl+U clears the answer back to `null`.

When `horizontal` is true, options appear in a row and Left/Right move the highlight. Disabled options remain visible but are skipped and cannot be toggled. If `maxSelections` is reached, additional selections are refused interactively and a short feedback message explains the cap. F1 identifies the control as `checkbox group`.

## How its features are accessed

A minimal form usage supplies the option set:

```dart
SingleForm(
  onSubmit: (values) {},
  children: [
    CheckboxGroup<String>(
      label: 'channels',
      options: const [
        ChoiceOption(value: 'email', label: 'Email'),
        ChoiceOption(value: 'slack', label: 'Slack'),
      ],
    ),
  ],
)
```

`initialValues` seeds selected values in first-selection order. Options marked `initiallySelected` can also seed the group when no explicit list is supplied:

```dart
CheckboxGroup<String>(
  label: 'channels',
  initialValues: const ['email'],
  options: const [
    ChoiceOption(value: 'email', label: 'Email'),
    ChoiceOption(value: 'slack', label: 'Slack'),
  ],
)
```

`minSelections` declares the application's expected minimum, but the control does not validate it. `maxSelections` is enforced during toggling. `horizontal` changes presentation and arrow direction:

```dart
CheckboxGroup<String>(
  label: 'top priorities',
  minSelections: 1,
  maxSelections: 2,
  horizontal: true,
  options: const [
    ChoiceOption(value: 'speed', label: 'Speed'),
    ChoiceOption(value: 'safety', label: 'Safety'),
    ChoiceOption(value: 'cost', label: 'Cost'),
  ],
)
```

`standaloneFocused` does not affect behavior inside a `SingleForm`.

## What Submit emits

Submit emits the committed ordered list, or `null` when unanswered:

```dart
// If the label is 'channels':
values['channels'] // type: List<String>? in this example
```

Because selection order is preserved, `['slack', 'email']` and `['email', 'slack']` are different submitted answers. Application validation decides whether order, count, emptiness, or `null` is meaningful.
