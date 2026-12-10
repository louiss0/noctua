---
title: About DecimalRangeField
description: The conceptual role of DecimalRangeField in Noctua.
sidebar:
  label: DecimalRangeField
  order: 5
---

`DecimalRangeField` is the spatial numeric editing model for fractional values. It combines the range's position-on-a-track metaphor with decimal-aware stepping, so fractional positions remain clean numbers instead of accumulating floating-point noise.

Imagine an audio-mixing single form. The user focuses `gain`, sees a track positioned partway along its length, and slides it in fine `0.1` increments. The user experiences continuous-feeling adjustment while the answer stays a tidy decimal.

## What it expresses

The answer is a non-nullable finite `double` that always exists. The interval is the world of the answer: `minimum` and `maximum` default to `0.0` through `100.0` and every position within them is valid. Decimal steps are snapped with decimal-aware rounding, so `0.3` really is `0.3`.

As with the integer range, there is no unanswered state and no invalid state. The control trades expressiveness outside the interval for a guarantee of a well-formed answer at every moment.

## How it behaves in a single form

The range is one focus stop in Tab traversal. Right and Up increment by `step`; Left and Down decrement. PageUp and PageDown move by `pageStep`, defaulting to ten steps. Home and End jump to the interval ends. Movement clamps at the bounds.

The track shows the proportional position within `trackWidth` terminal cells. F1 identifies the control as `decimal range` and lists the same key vocabulary as the integer range, so the two controls feel like one family.

## How its features are accessed

A minimal usage uses the default zero-to-one-hundred interval:

```dart
SingleForm(
  onSubmit: (values) {},
  children: const [
    DecimalRangeField(label: 'gain'),
  ],
)
```

`initialValue`, `minimum`, and `maximum` define the fractional interval and starting position:

```dart
DecimalRangeField(
  label: 'threshold',
  initialValue: 0.5,
  minimum: 0.0,
  maximum: 1.0,
)
```

`step` and `pageStep` control granularity, and `trackWidth` shapes the spatial display without affecting answer precision:

```dart
DecimalRangeField(
  label: 'confidence',
  step: 0.05,
  pageStep: 0.25,
  trackWidth: 30,
)
```

Inside a `SingleForm`, `standaloneFocused` is ignored.

## What Submit emits

Submit emits a non-nullable finite `double` under the label:

```dart
// If the label is 'gain':
values['gain'] // type: double, never null, always within the interval
```

The answer arrives already numeric, bounded, and cleanly snapped, so the application's validation work is about meaning rather than shape.
