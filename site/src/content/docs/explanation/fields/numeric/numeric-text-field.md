---
title: About NumericTextField
description: The conceptual role of NumericTextField in Noctua.
sidebar:
  label: NumericTextField
  order: 1
---

`NumericTextField` is the transcription numeric editing model: a text editor that expects digits but refuses to guess what the user meant. It exists because numeric input often passes through states—`-`, `.`, `1.`, leading zeroes—that are not valid numbers yet must not be destroyed mid-edit.

Imagine a service-configuration single form. The user focuses `port` and types `080`. Should that become `80`? The field refuses to decide. The application owns that rule, so the field preserves the exact text.

## What it expresses

The answer is the exact typed `String`, including signs, leading zeroes, malformed input, and unfinished input. Numeric mode, minimum, maximum, and step are never validation gates: they influence optional keyboard stepping only and never block typing or submission.

This is the deep difference from steppers and ranges. A numeric text field expresses *what the user typed*; a stepper expresses *a number the control itself maintains*.

## How it behaves in a single form

The field is one focus stop in Tab traversal. Printable keys insert text and Backspace deletes it, exactly like other single-line text editors; plain Enter is consumed by the editor and does not activate Submit. Ctrl+U clears the entire value, making it easy to restart a numeric answer.

When `keyboardStepping` is enabled, Up and Down adjust the current text numerically: the text is parsed according to `mode`, snapped to `step` increments anchored at `minimum` (or zero), clamped to the configured bounds, and written back as text. Unparseable text cannot be stepped. F1 identifies the control as `numeric text`.

## How its features are accessed

A minimal usage is an exact-text numeric answer:

```dart
SingleForm(
  onSubmit: (values) {},
  children: const [
    NumericTextField(label: 'port'),
  ],
)
```

`initialValue` seeds text, while `placeholder` and `width` shape the editing surface:

```dart
NumericTextField(
  label: 'port',
  initialValue: '8080',
  placeholder: 'e.g. 8080',
  width: 12,
)
```

`keyboardStepping` opts into arrow-key adjustment, using `mode`, `minimum`, `maximum`, and `step`—still without validating typed input:

```dart
NumericTextField(
  label: 'discount',
  mode: NumericTextMode.decimal,
  keyboardStepping: true,
  minimum: 0,
  maximum: 50,
  step: 0.5,
)
```

Inside a `SingleForm`, `standaloneFocused` is ignored.

## What Submit emits

Submit emits the exact text as a `String` under the label:

```dart
// If the label is 'port':
values['port'] // type: String, possibly '080', '-', or ''
```

The application parses and validates. If the answer should always be a typed number instead, a stepper or range expresses that contract more honestly.
