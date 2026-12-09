---
title: About CheckboxGroup
description: The conceptual role of CheckboxGroup in Noctua.
sidebar:
  label: CheckboxGroup
  order: 3
---

`CheckboxGroup` is an always-visible multiple-choice group. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when users need to compare and select any number of options. The answer preserves the order in which values were selected.

## How to think about it

A checkbox group makes multiplicity visible. It is often clearer than hiding additive selection behind a compact control.

Choice fields are appropriate when the application owns the set of meaningful answers. They separate user-facing option language from typed application values.

## Illustration

```dart
CheckboxGroup<String>(label: 'channels', options: [ChoiceOption(value: 'email', label: 'Email')])
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
