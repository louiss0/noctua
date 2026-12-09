---
title: About SwitchField
description: The conceptual role of SwitchField in Noctua.
sidebar:
  label: SwitchField
  order: 2
---

`SwitchField` is a strict boolean control with switch presentation. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it for persistent settings that feel turned off or on. Its answer is the same strict boolean model as a checkbox.

## How to think about it

The switch metaphor is about continuity and state. It communicates a setting rather than a one-time acknowledgement.

Boolean fields are small but opinionated: some represent definite state, while yes/no input can preserve the difference between negative intent and no answer.

## Illustration

```dart
SwitchField(label: 'enable notifications')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
