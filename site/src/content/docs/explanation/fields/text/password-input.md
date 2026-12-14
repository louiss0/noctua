---
title: About PasswordInput
description: The conceptual role of PasswordInput in Noctua.
sidebar:
  label: PasswordInput
  order: 7
---

![PasswordInput example](/assets/fields/password-input.png)

`PasswordInput` is exact text with display masking. It exists for secrets and credentials whose answer must be preserved precisely while their visible representation should not expose every character on the terminal.

Imagine a deployment-credential single form. The user focuses `api token`, types a secret, and sees mask glyphs instead of the token. The masking changes what bystanders can read, not what the field remembers.

## What it expresses

The answer is the exact current secret `String`. Masking is display-only: character-for-character fidelity remains part of the answer, including whitespace, capitalization, punctuation, and empty input.

The component deliberately does not provide encryption, secure storage, password confirmation pairing, strength measurement, or reveal behavior. It expresses a secret-shaped input while leaving credential policy and lifecycle decisions to the application.

## How it behaves in a single form

Tab and Shift+Tab move focus through the form. While the password editor is focused, printable keys insert text and Backspace deletes it, but the editor renders the obscuring character instead of the typed characters. Plain Enter is consumed by the single-line editor rather than activating Submit.

Because the field is marked sensitive, review surfaces can mask its answer by default. That protection is presentational; it does not transform the submitted value. F1 identifies the control as `password` and shows the ordinary editing keys.

## How its features are accessed

A minimal form usage only needs the secret's label:

```dart
SingleForm(
  onSuccess: (values) => null,
  children: const [
    PasswordInput(label: 'api token'),
  ],
)
```

`obscuringCharacter` changes the visible mask glyph. The answer remains the unmasked exact text:

```dart
PasswordInput(
  label: 'api token',
  obscuringCharacter: '*',
)
```

`initialValue`, `placeholder`, and `width` shape the editing surface. An initial secret is only a seed; the user can edit or replace it afterward:

```dart
PasswordInput(
  label: 'passphrase',
  initialValue: 'temporary',
  placeholder: 'Enter passphrase',
  width: 24,
)
```

`standaloneFocused` is irrelevant inside a `SingleForm`, where the form controller owns focus.

## What Submit emits

Submit emits the exact unmasked secret as a `String` under the label:

```dart
// If the label is 'api token':
values['api token'] // type: String
```

The form does not hash, encrypt, store, or validate the secret. The consuming application receives the exact string and is responsible for handling it according to its security requirements.
