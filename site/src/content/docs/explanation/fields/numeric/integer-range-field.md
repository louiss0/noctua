---
title: About IntegerRangeField
description: The conceptual role of IntegerRangeField in Noctua.
sidebar:
  label: IntegerRangeField
  order: 4
---

`IntegerRangeField` is the spatial numeric editing model for whole numbers. A stepper asks the user to count clicks; a range shows the answer as a position on a track, so the user thinks in terms of *where along the scale* rather than *how many steps*.

Imagine a volume-control single form. The user focuses `volume`, sees a track filled to the middle, and slides right. The spatial metaphor communicates magnitude at a glance in a way a bare number cannot.

## What it expresses

The answer is a non-nullable `int` that always exists. Unlike the steppers, bounds are not optional decoration: the range is defined by `minimum` and `maximum`, defaulting to `0` through `100`. Every position on the track is a valid answer, so there is no invalid state and no unanswered state.

Choosing a range means accepting that the bounded interval is the whole world of the answer. Values outside it are not merely invalid—they are inexpressible.

## How it behaves in a single form

The range is one focus stop in Tab traversal. Right and Up increment by `step`; Left and Down decrement. PageUp and PageDown move by `pageStep`, defaulting to ten steps. Home jumps to `minimum` and End to `maximum`. Movement clamps at the bounds because the bounds define the control.

The track visualizes the current position proportionally within `trackWidth` terminal cells. F1 identifies the control as `integer range` and lists the adjustment keys.

## How its features are accessed

A minimal usage uses the default zero-to-one-hundred interval:

```dart
SingleForm(
  onSubmit: (values) {},
  children: const [
    IntegerRangeField(label: 'volume'),
  ],
)
```

`initialValue`, `minimum`, and `maximum` define the interval and starting position:

```dart
IntegerRangeField(
  label: 'brightness',
  initialValue: 50,
  minimum: 0,
  maximum: 100,
)
```

`step` and `pageStep` control movement granularity, while `trackWidth` shapes how much terminal space the spatial visualization occupies:

```dart
IntegerRangeField(
  label: 'contrast',
  step: 5,
  pageStep: 20,
  trackWidth: 24,
)
```

`trackWidth` is visual only; it does not change the answer's precision. Inside a `SingleForm`, `standaloneFocused` is ignored.

## What Submit emits

Submit emits a non-nullable `int` under the label:

```dart
// If the label is 'volume':
values['volume'] // type: int, never null, always within the interval
```

Because the answer can never be absent or out of bounds, application validation focuses on meaning rather than shape—for example, whether the chosen volume is appropriate for the environment described by other answers.
