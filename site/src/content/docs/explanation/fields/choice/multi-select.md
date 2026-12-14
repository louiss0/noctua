---
title: About MultiSelect
description: The conceptual role of MultiSelect in Noctua.
sidebar:
  label: MultiSelect
  order: 3
---

![MultiSelect example](/assets/fields/multi-select.png)

`MultiSelect` is the always-visible multiple-choice editing model. It is for answers in which several independent options may be true at once and comparing those options side by side helps the user understand the set being built.

Imagine a notification single form. The user focuses `channels`, sees Email, Slack, and Webhook, and turns several of them on. The control expresses a collection of selections rather than one mutually exclusive choice.

## What it expresses

The answer is `List<T>?`. `null` means the control has not been meaningfully answered or has been cleared. A list means selection has occurred; selected values preserve the order in which the user selected them. An empty list is meaningful as an explicit answer after the user has interacted, so it is distinct from `null`.

The visible option label is not the submitted value. `ChoiceOption.value` is the typed application value, while labels, descriptions, disabled state, and initial selection shape presentation and interaction.

## How it behaves in a single form

The control is one focus stop in Tab traversal. In the default vertical arrangement, Up and Down move the highlight without changing selections. Enter or Space toggles the highlighted enabled option. Ctrl+U clears the answer back to `null`.

When `horizontal` is true, options appear in a row and Left/Right move the highlight. Disabled options remain visible but are skipped and cannot be toggled. If `maxSelections` is reached, additional selections are refused interactively and a short feedback message explains the cap. F1 identifies the control as `multi select`.

## Choosing the marker look

`markerStyle` chooses the visual marker family without changing selection behavior. `MultiSelect` defaults to `ChoiceMarkerStyle.checkbox`; `radio`, `bullet`, `arrow`, and `star` are also available:

```dart
MultiSelect<String>(
  label: 'channels',
  markerStyle: ChoiceMarkerStyle.arrow,
  options: const [
    ChoiceOption(value: 'email', label: 'Email'),
    ChoiceOption(value: 'slack', label: 'Slack'),
  ],
)
```

The marker choice is presentation-only. It does not alter focus order, keys, maximum-selection enforcement, ordering, nullability, typed values, or submission order. In an ASCII theme, every marker family has a strict-printable-ASCII presentation.

## How its features are accessed

A minimal form usage supplies the option set:

```dart
SingleForm(
  onSuccess: (values) => null,
  children: [
    MultiSelect<String>(
      label: 'channels',
      options: const [
        ChoiceOption(value: 'email', label: 'Email'),
        ChoiceOption(value: 'slack', label: 'Slack'),
      ],
    ),
  ],
)
```

`initialValues` seeds selected values in first-selection order. Options marked `initiallySelected` can also seed the control when no explicit list is supplied:

```dart
MultiSelect<String>(
  label: 'channels',
  initialValues: const ['email'],
  options: const [
    ChoiceOption(value: 'email', label: 'Email'),
    ChoiceOption(value: 'slack', label: 'Slack'),
  ],
)
```

`maxSelections` is enforced during toggling; minimum counts belong to application validation. `horizontal` changes presentation and arrow direction:

```dart
MultiSelect<String>(
  label: 'top priorities',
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
