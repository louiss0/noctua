---
title: About IntegerRangeField
description: The conceptual role of IntegerRangeField in Noctua.
sidebar:
  label: IntegerRangeField
  order: 4
---

`IntegerRangeField` is a typed integer control for position within an interval. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when the endpoints of an integer interval help explain the value. The control makes position within the range part of the interaction.

## How to think about it

A range is about scale, not merely stepping. It is useful when minimum and maximum give meaning to the answer.

Numeric fields divide exact numeric text from controls that adjust typed numeric values. That distinction prevents premature coercion.

## Illustration

```dart
IntegerRangeField(label: 'retries', minimum: 0, maximum: 10)
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
