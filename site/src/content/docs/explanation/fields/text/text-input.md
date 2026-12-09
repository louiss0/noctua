---
title: About TextInput
description: The conceptual role of TextInput in Noctua.
sidebar:
  label: TextInput
  order: 1
---

`TextInput` is the baseline single-line text control. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when the application needs free exact text and no more specialized editing model applies. It preserves whitespace, punctuation, blank input, and unfinished input exactly as typed.

## How to think about it

TextInput is the control against which the semantic text inputs should be understood: those inputs communicate intent, but this one makes no additional promise.

Text fields preserve the act of typing. They are appropriate when exact characters, partial input, or free expression matter more than immediate domain correctness.

## Illustration

```dart
TextInput(label: 'project name')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
