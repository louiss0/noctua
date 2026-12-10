---
title: About IntegerStepperField
description: The conceptual role of IntegerStepperField in Noctua.
sidebar:
  label: IntegerStepperField
  order: 2
---

`IntegerStepperField` is the adjustment numeric editing model for whole numbers. Instead of transcribing what the user types, the control maintains a valid integer at all times and lets the user nudge it by well-defined increments.

Imagine a batch-processing single form. The user reaches `batch size` showing `100`, taps Up twice, and the answer becomes `110` in steps of five. There is no moment in which the control holds invalid or partial input.

## What it expresses

The answer is a non-nullable `int`. It always exists: the initial value defaults to `minimum` when configured, otherwise zero, and is snapped to the step grid. Because the user cannot type freely, the control never needs the application to parse or reject malformed input—the malformed-input problem is removed by design.

The trade-off is expressive range: the user cannot enter values off the step grid or outside the bounds. Choosing a stepper is choosing that constraint.

## How it behaves in a single form

The stepper is one focus stop in Tab traversal. Up and Right increment by `step`; Down and Left decrement. PageUp and PageDown move by `pageStep`, which defaults to ten steps. When inclusive `minimum` or `maximum` bounds are configured, Home and End jump directly to them, and all movement clamps at the bounds.

F1 identifies the control as `integer stepper` and lists the stepping keys, making the adjustment model discoverable in the running form.

## How its features are accessed

A minimal usage starts at zero with unit steps:

```dart
SingleForm(
  onSubmit: (values) {},
  children: const [
    IntegerStepperField(label: 'batch size'),
  ],
)
```

`initialValue`, `minimum`, and `maximum` define where the answer starts and how far it can travel:

```dart
IntegerStepperField(
  label: 'retries',
  initialValue: 3,
  minimum: 0,
  maximum: 10,
)
```

`step` and `pageStep` shape the increments the user can feel under the keys:

```dart
IntegerStepperField(
  label: 'batch size',
  step: 5,
  pageStep: 25,
)
```

Inside a `SingleForm`, `standaloneFocused` is ignored.

## What Submit emits

Submit emits a non-nullable `int` under the label:

```dart
// If the label is 'batch size':
values['batch size'] // type: int, never null, always on the step grid
```

Application validation can still reject the number—for example, because it conflicts with another answer—but it never needs to parse or defend against malformed text.
