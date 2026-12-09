---
title: About NumericTextField
description: The conceptual role of NumericTextField in Noctua.
sidebar:
  label: NumericTextField
  order: 1
---

`NumericTextField` is a numeric-shaped text input that emits exact text. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when the application owns parsing or when representation details such as leading zeroes and unfinished input matter. Optional stepping can interpret the text, but typing remains text.

## How to think about it

This is numeric-shaped writing, not a typed number control. It preserves uncertainty instead of coercing it away.

Numeric fields divide exact numeric text from controls that adjust typed numeric values. That distinction prevents premature coercion.

## Illustration

```dart
NumericTextField(label: 'port')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
