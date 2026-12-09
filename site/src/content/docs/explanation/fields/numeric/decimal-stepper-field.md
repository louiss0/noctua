---
title: About DecimalStepperField
description: The conceptual role of DecimalStepperField in Noctua.
sidebar:
  label: DecimalStepperField
  order: 3
---

`DecimalStepperField` is a typed decimal adjustment control. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when the user tunes a decimal value through controlled increments. It emits a finite double.

## How to think about it

The stepper favors adjustment over exact textual representation. Domain precision rules still belong to the application.

Numeric fields divide exact numeric text from controls that adjust typed numeric values. That distinction prevents premature coercion.

## Illustration

```dart
DecimalStepperField(label: 'threshold')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
