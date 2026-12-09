---
title: About MultiFilePickerInput
description: The conceptual role of MultiFilePickerInput in Noctua.
sidebar:
  label: MultiFilePickerInput
  order: 4
---

`MultiFilePickerInput` is a filesystem browser for ordered multiple selection. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when users should browse for several files or directories and the resulting order matters.

## How to think about it

It combines discovery with accumulation. The field owns browsing and selection state, not the operation that will consume those paths.

File fields represent paths, not file contents or filesystem policy. They preserve exactly where the user says something is.

## Illustration

```dart
MultiFilePickerInput(label: 'attachments')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
