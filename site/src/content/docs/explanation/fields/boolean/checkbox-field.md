---
title: About CheckboxField
description: The conceptual role of CheckboxField in Noctua.
sidebar:
  label: CheckboxField
  order: 1
---

`CheckboxField` is a strict boolean control with checkbox presentation. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it for independent acknowledgements or selections that are naturally false or true. It always has a boolean answer.

## How to think about it

A checkbox is appropriate when false is a legitimate state, not when the application must distinguish false from unanswered.

Boolean fields are small but opinionated: some represent definite state, while yes/no input can preserve the difference between negative intent and no answer.

## Illustration

```dart
CheckboxField(label: 'subscribe')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
