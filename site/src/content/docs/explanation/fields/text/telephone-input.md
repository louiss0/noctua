---
title: About TelephoneInput
description: The conceptual role of TelephoneInput in Noctua.
sidebar:
  label: TelephoneInput
  order: 6
---

`TelephoneInput` is exact text with a telephone-shaped intention. It is useful when a single form needs a number as the user wrote it, especially because telephone formatting rules vary across regions and applications.

Imagine an on-call setup form. The user reaches `on-call phone`, types `+1 555-0100`, and expects the punctuation and country code to remain intact. The field preserves that representation rather than reducing it prematurely to digits.

## What it expresses

The answer is the exact current `String`. The field does not strip spaces, validate country codes, require parentheses, normalize to E.164, or reject letters and punctuation. It expresses the user's telephone-shaped text, not a canonical phone-number object.

That distinction is valuable. Formatting can be meaningful to the user, while canonicalization rules belong to the application or a specialized phone-number library. Noctua avoids hiding either the original characters or the policy decision.

## How it behaves in a single form

In a `SingleForm`, Tab and Shift+Tab move focus normally. When the telephone field is focused, printable keys insert text and Backspace deletes it. Plain Enter is consumed by the single-line editor instead of activating Submit.

The field does not interrupt the user when the number is incomplete or formatted unexpectedly. F1 opens generated help and identifies the control as `telephone text`, making the intended kind of answer visible without claiming correctness.

## How its features are accessed

The simplest usage supplies the label that becomes both visible text and submission key:

```dart
SingleForm(
  onSubmit: (values) {},
  children: const [
    TelephoneInput(label: 'on-call phone'),
  ],
)
```

`initialValue` seeds a number the user can edit:

```dart
TelephoneInput(
  label: 'on-call phone',
  initialValue: '+1 555-0100',
)
```

`placeholder` can communicate a preferred format, while `width` fits the expected length:

```dart
TelephoneInput(
  label: 'on-call phone',
  placeholder: '+1 555-0199',
  width: 24,
)
```

Neither feature enforces the format. They shape expectation and presentation only. Inside a form, `standaloneFocused` is ignored because focus traversal belongs to the form.

## What Submit emits

Submit emits the exact telephone text as a `String` under the label:

```dart
// If the label is 'on-call phone':
values['on-call phone'] // type: String
```

The application can then validate, normalize, or reject the value according to its own region, carrier, and formatting requirements. The submitted artifact remains the user's exact input.
