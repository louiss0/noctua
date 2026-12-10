---
title: About DecimalStepperField
description: The conceptual role of DecimalStepperField in Noctua.
sidebar:
  label: DecimalStepperField
  order: 3
---

`DecimalStepperField` is the adjustment numeric editing model for fractional numbers. Its interaction contract matches the integer stepper, but the answer is a finite `double` and steps are snapped with decimal-aware rounding so that repeated increments do not accumulate binary floating-point artifacts.

Imagine a display-configuration single form. The user reaches `opacity` showing `1.0`, taps Down twice with a step of `0.1`, and sees `0.8`—not `0.7999999999999999`. Decimal-aware snapping is what makes a fractional stepper feel honest.

## What it expresses

The answer is a non-nullable finite `double`. It always exists, defaults to `minimum` when configured or zero otherwise, and stays snapped to the decimal step grid within the inclusive bounds.

As with all steppers, the user cannot express values off the grid or outside the bounds. That is the meaning of choosing adjustment over transcription.

## How it behaves in a single form

The stepper is one focus stop in Tab traversal. Up and Right increment by `step`; Down and Left decrement. PageUp and PageDown move by `pageStep`—ten steps by default. Home and End jump to configured inclusive bounds, and all movement clamps within them.

F1 identifies the control as `decimal stepper` and lists the same key vocabulary as the integer stepper, so users do not need to relearn the control for fractional answers.

## How its features are accessed

A minimal usage starts at zero with unit steps:

```dart
SingleForm(
  onSubmit: (values) {},
  children: const [
    DecimalStepperField(label: 'timeout seconds'),
  ],
)
```

`initialValue`, `minimum`, and `maximum` frame the numeric territory:

```dart
DecimalStepperField(
  label: 'scale factor',
  initialValue: 2.5,
  minimum: 0.5,
  maximum: 4.0,
)
```

`step` and `pageStep` shape the feel of adjustment for fractional values:

```dart
DecimalStepperField(
  label: 'opacity',
  step: 0.1,
  pageStep: 0.5,
)
```

Inside a `SingleForm`, `standaloneFocused` is ignored.

## What Submit emits

Submit emits a non-nullable finite `double` under the label:

```dart
// If the label is 'opacity':
values['opacity'] // type: double, never null, snapped to the step grid
```

The value is already a number, so the application validates meaning—magnitude, combinations with other answers—rather than syntax.
