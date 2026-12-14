---
title: About CheckboxField
description: The conceptual role of CheckboxField in Noctua.
sidebar:
  label: CheckboxField
  order: 1
---

![CheckboxField example](/assets/fields/checkbox-field.png)

`CheckboxField` is the strict boolean editing model. It expresses a two-state answer that is never absent: either the box is checked or it is not.

Imagine a project single form. The user reaches `public`, sees an unchecked box, presses Space, and the project is now marked public. There is no third state hiding inside the control—unchecked is itself an answer.

## What it expresses

The answer is a non-nullable `bool`. This is the central semantic choice: `false` is a real answer, not a lack of answer. A checkbox claims that the application does not need to distinguish "the user said no" from "the user never addressed the question," because the initial state already means something.

If that distinction matters, `ConfirmField` is the honest control. The checkbox is for settings, flags, and toggles where a default state is a legitimate answer.

## How it behaves in a single form

Tab and Shift+Tab move focus through the form; the checkbox is one focus stop. Enter or Space toggles the value. There are no other editing keys because there is no intermediate state to edit: the answer is the toggle state itself.

F1 opens generated help, where the control appears as `checkbox` with the toggle keys listed. Because the state is fully visible, the user can always predict what Submit will emit.

## How its features are accessed

A minimal form usage supplies the label:

```dart
SingleForm(
  onSuccess: (values) => null,
  children: const [
    CheckboxField(label: 'public'),
  ],
)
```

`initialValue` seeds the starting state. Unchecked is the default, so an application that wants an opt-out checkbox seeds `true`:

```dart
CheckboxField(
  label: 'public',
  initialValue: true,
)
```

The seed is a starting point, not a binding: the user's toggles replace it. Inside a `SingleForm`, `standaloneFocused` is ignored because focus belongs to the form controller.

## What Submit emits

Submit emits a non-nullable `bool` under the label:

```dart
// If the label is 'public':
values['public'] // type: bool, never null
```

The form never emits `null` for this control. If the application needs to know whether the user actively confirmed the setting, it must model that as a separate question or use `ConfirmField`.
