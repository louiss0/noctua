---
title: About EmailInput
description: The conceptual role of EmailInput in Noctua.
sidebar:
  label: EmailInput
  order: 4
---

`EmailInput` is a semantic single-line control for email-like text. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when the interface should communicate that an email address is expected. The answer remains exact text, including malformed or unfinished input.

## How to think about it

EmailInput names intent; it does not prove correctness. Applications differ in whether they require display names, canonical domains, plus addressing, or mere email-shaped text.

Text fields preserve the act of typing. They are appropriate when exact characters, partial input, or free expression matter more than immediate domain correctness.

## Illustration

```dart
EmailInput(label: 'contact email')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
