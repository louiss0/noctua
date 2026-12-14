---
title: About SwitchField
description: The conceptual role of SwitchField in Noctua.
sidebar:
  label: SwitchField
  order: 2
---

![SwitchField example](/assets/fields/switch-field.png)

`SwitchField` is the strict boolean editing model dressed as a switch. Its answer semantics are identical to `CheckboxField`; what differs is the metaphor the user sees.

Imagine a server-configuration single form. The user reaches `enabled`, sees a switch in the off position, and presses Space to flip it on. A switch suggests a state that takes effect as a mode of the system, rather than a box being ticked on a list.

## What it expresses

The answer is a non-nullable `bool`. Like the checkbox, `false` is a real answer: off means off. The control never produces `null`, so the application cannot use it to detect whether the user engaged with the question.

The choice between checkbox and switch is presentational and rhetorical, not semantic. A switch reads naturally for enablement and activation; a checkbox reads naturally for agreement and inclusion in a list.

## How it behaves in a single form

The switch is one focus stop in the form's Tab traversal. Enter or Space toggles between on and off. There is no intermediate editing state: the visual position is the answer.

F1 identifies the control as `switch` in generated help and lists the toggle keys, so the interaction is discoverable without reading documentation.

## How its features are accessed

A minimal form usage supplies only the label:

```dart
SingleForm(
  onSuccess: (values) => null,
  children: const [
    SwitchField(label: 'enabled'),
  ],
)
```

`initialValue` seeds the starting position. Seeding `true` presents the feature as already on, and the user can flip it off before submitting:

```dart
SwitchField(
  label: 'telemetry',
  initialValue: true,
)
```

The visual difference from a checkbox does not change the submission contract. `standaloneFocused` is ignored inside a form.

## What Submit emits

Submit emits a non-nullable `bool` under the label:

```dart
// If the label is 'telemetry':
values['telemetry'] // type: bool, never null
```

Because the answer can never be absent, application validation rarely has anything to check on this control itself; the interesting rules usually concern how the boolean combines with other answers.
