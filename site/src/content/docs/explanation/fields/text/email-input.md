---
title: About EmailInput
description: The conceptual role of EmailInput in Noctua.
sidebar:
  label: EmailInput
  order: 4
---

`EmailInput` is exact text with an email-shaped intention. It tells the reader what kind of answer the application expects, but it does not pretend that a text field can know what counts as a valid address in every domain.

Imagine an account single form. The user reaches `work email`, types an address, and submits it. The field's promise is not “this is a real mailbox.” Its promise is “these are exactly the characters the user supplied for an email-shaped answer.”

## What it expresses

The answer is the exact current `String`. Noctua does not validate the address, normalize casing, trim whitespace, add a domain, or reject malformed input. Even an unfinished address remains part of the answer state.

This separation keeps policy outside the component. Some applications require a corporate domain, some accept plus addressing, some validate only syntactically, and others verify ownership asynchronously. The field expresses intended input, not proof of correctness.

## How it behaves in a single form

Tab and Shift+Tab move through the single form. While `EmailInput` is focused, printable keys insert text, Backspace deletes it, and ordinary text editing behaves like the other single-line text fields. Plain Enter is consumed by the editor rather than activating Submit.

The user receives no inline judgment from Noctua merely because the text lacks `@` or a domain. F1 opens generated help and identifies the control as `email text`, which communicates intent without turning the component into a validator.

## How its features are accessed

A minimal single form can use the semantic field in place of plain text:

```dart
SingleForm(
  onSubmit: (values) {},
  children: const [
    EmailInput(label: 'work email'),
  ],
)
```

`initialValue` seeds an existing or suggested address. The user can replace it freely because the seed does not control later state:

```dart
EmailInput(
  label: 'work email',
  initialValue: 'ada@example.com',
)
```

`placeholder` communicates format expectations, while `width` adapts the editor to longer addresses:

```dart
EmailInput(
  label: 'work email',
  placeholder: 'you@company.com',
  width: 44,
)
```

None of these features adds validation. They only shape the editing surface. Inside a form, `standaloneFocused` is ignored because the form controls focus.

## What Submit emits

Submit emits the exact typed address text as a `String` under the label:

```dart
// If the label is 'work email':
values['work email'] // type: String
```

The value can be empty, malformed, unverified, or valid only according to rules the library does not know. Application-owned validation decides which of those outcomes is acceptable and what error or recovery should follow.
