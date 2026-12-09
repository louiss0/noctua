---
title: About IntegerStepperField
description: The conceptual role of IntegerStepperField in Noctua.
sidebar:
  label: IntegerStepperField
  order: 2
---

`IntegerStepperField` is a typed integer adjustment control. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when the user tunes a whole-number value and the control can own stepping, snapping, and bounds.

## How to think about it

A stepper is not for transcribing numeric text. It produces an int because the interaction itself is numeric.

Numeric fields divide exact numeric text from controls that adjust typed numeric values. That distinction prevents premature coercion.

## Illustration

```dart
IntegerStepperField(label: 'workers')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
