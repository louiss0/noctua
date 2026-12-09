---
title: About TelephoneInput
description: The conceptual role of TelephoneInput in Noctua.
sidebar:
  label: TelephoneInput
  order: 6
---

`TelephoneInput` is a semantic single-line control for telephone-like text. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when the prompt concerns a phone number. It preserves exact input rather than imposing one national or international format.

## How to think about it

Telephone formats are contextual. The field can communicate intent, but only the application knows whether extensions, country codes, spaces, or local formats are valid.

Text fields preserve the act of typing. They are appropriate when exact characters, partial input, or free expression matter more than immediate domain correctness.

## Illustration

```dart
TelephoneInput(label: 'phone')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
