---
title: About PasswordInput
description: The conceptual role of PasswordInput in Noctua.
sidebar:
  label: PasswordInput
  order: 7
---

`PasswordInput` is a text control whose display is masked. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it for secrets and credentials. Masking protects the screen, while the exact typed text remains the answer.

## How to think about it

Masking is presentation, not transformation. The field does not hash, validate, strengthen, or otherwise reinterpret the secret.

Text fields preserve the act of typing. They are appropriate when exact characters, partial input, or free expression matter more than immediate domain correctness.

## Illustration

```dart
PasswordInput(label: 'password')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
