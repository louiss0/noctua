---
title: About CompactMultiSelect
description: The conceptual role of CompactMultiSelect in Noctua.
sidebar:
  label: CompactMultiSelect
  order: 4
---

`CompactMultiSelect` is a collapsed multiple-choice control. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when several values can be selected but space or emphasis makes an always-visible group undesirable.

## How to think about it

While expanded, toggling builds a temporary selection. Enter commits it; Escape or focus loss cancels uncommitted exploration.

Choice fields are appropriate when the application owns the set of meaningful answers. They separate user-facing option language from typed application values.

## Illustration

```dart
CompactMultiSelect<String>(label: 'features', options: [ChoiceOption(value: 'search', label: 'Search')])
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
