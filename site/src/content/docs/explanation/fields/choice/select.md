---
title: About Select
description: The conceptual role of Select in Noctua.
sidebar:
  label: Select
  order: 1
---

![Select example](/assets/fields/select.png)

`Select` is the always-visible single-choice editing model. It is for one answer drawn from a closed set when seeing every possibility helps the user compare the consequences before committing.

Imagine a release single form. The user reaches `environment`, moves through `Development`, `Staging`, and `Production`, and deliberately activates one. The visible list keeps the alternatives present; the answer remains uncommitted until a choice is activated or seeded.

## What it expresses

The answer is either one typed option value or `null`. `null` means no option has been committed; it is not the same as choosing a value that happens to represent "none." A `ChoiceOption` separates the visible `label` from the typed `value` placed in the submission map, so interface language and application data can evolve independently.

Options can also carry a `description`, can be disabled while remaining visible, and can be marked `initiallySelected`. Selection is meaningful only when it comes from an enabled option or an explicit seed.

## How it behaves in a single form

Tab and Shift+Tab move focus through the single form; the whole select is one focus stop. In the default vertical arrangement, Up and Down move the option highlight without changing the answer. Enter or Space commits the highlighted enabled option. Ctrl+U clears the committed answer back to `null`.

When `horizontal` is true, the options are presented in one row and Left/Right perform the same highlight movement. Disabled options are skipped by movement and cannot be activated. F1 opens generated help, where the control appears as `single select` with these keys.

## Choosing the marker look

`markerStyle` chooses the visual marker family without changing the editing model or submitted value. `Select` defaults to `ChoiceMarkerStyle.radio`; `checkbox`, `bullet`, `arrow`, and `star` are also available:

```dart
Select<String>(
  label: 'environment',
  markerStyle: ChoiceMarkerStyle.star,
  options: const [
    ChoiceOption(value: 'dev', label: 'Development'),
    ChoiceOption(value: 'prod', label: 'Production'),
  ],
)
```

The marker choice is presentation-only. It does not alter focus order, keys, nullability, typed values, or submission order. In an ASCII theme, every marker family has a strict-printable-ASCII presentation.

## How its features are accessed

A minimal form usage supplies the closed set of options:

```dart
SingleForm(
  onSuccess: (values) => null,
  children: [
    Select<String>(
      label: 'environment',
      options: const [
        ChoiceOption(value: 'dev', label: 'Development'),
        ChoiceOption(value: 'prod', label: 'Production'),
      ],
    ),
  ],
)
```

`initialValue` seeds a typed answer directly. Alternatively, an option can seed the control with `initiallySelected` when no explicit initial value is supplied:

```dart
Select<String>(
  label: 'environment',
  initialValue: 'dev',
  options: const [
    ChoiceOption(value: 'dev', label: 'Development'),
    ChoiceOption(value: 'prod', label: 'Production'),
  ],
)
```

Descriptions, disabled state, and horizontal layout change what the user can understand and reach, not the shape of the answer:

```dart
Select<String>(
  label: 'role',
  horizontal: true,
  options: const [
    ChoiceOption(value: 'member', label: 'Member'),
    ChoiceOption(
      value: 'admin',
      label: 'Admin',
      description: 'Can manage access',
    ),
    ChoiceOption(value: 'owner', label: 'Owner', disabled: true),
  ],
)
```

`standaloneFocused` is ignored inside a `SingleForm`, where focus belongs to the form controller.

## What Submit emits

Submit emits the selected typed value as `T`, or `null` when unanswered:

```dart
// If the label is 'environment' and Production was selected:
values['environment'] // 'prod', type: String in this example
```

The form does not require a selection. If the application considers `null` invalid, that rule belongs in application-owned validation after the faithful answer is emitted.
