---
title: About DecimalRangeField
description: The conceptual role of DecimalRangeField in Noctua.
sidebar:
  label: DecimalRangeField
  order: 5
---

`DecimalRangeField` is a typed decimal control for position within an interval. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when a decimal value is best understood as a position between bounds, such as intensity or ratio-like settings.

## How to think about it

The visible interval guides the user, but application-specific acceptance rules still belong outside the field.

Numeric fields divide exact numeric text from controls that adjust typed numeric values. That distinction prevents premature coercion.

## Illustration

```dart
DecimalRangeField(label: 'opacity', minimum: 0, maximum: 1)
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
