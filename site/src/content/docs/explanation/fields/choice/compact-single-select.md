---
title: About CompactSingleSelect
description: The conceptual role of CompactSingleSelect in Noctua.
sidebar:
  label: CompactSingleSelect
  order: 2
---

`CompactSingleSelect` is a collapsed single-choice control. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when one value must be chosen but the full option list does not need constant visibility. The collapsed row emphasizes the current answer or placeholder.

## How to think about it

The compact form trades scanability for density. Opening the list is a temporary exploration; choosing an option closes it.

Choice fields are appropriate when the application owns the set of meaningful answers. They separate user-facing option language from typed application values.

## Illustration

```dart
CompactSingleSelect<String>(label: 'region', options: [ChoiceOption(value: 'eu', label: 'Europe')])
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
