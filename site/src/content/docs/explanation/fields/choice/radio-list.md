---
title: About RadioList
description: The conceptual role of RadioList in Noctua.
sidebar:
  label: RadioList
  order: 1
---

`RadioList` is an always-visible single-choice list. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when seeing every option helps the user compare possibilities. Highlight movement and selection are distinct until the user activates an option.

## How to think about it

A radio list gives options visual presence. That costs space but makes the decision surface explicit.

Choice fields are appropriate when the application owns the set of meaningful answers. They separate user-facing option language from typed application values.

## Illustration

```dart
RadioList<String>(label: 'license', options: [ChoiceOption(value: 'mit', label: 'MIT')])
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
