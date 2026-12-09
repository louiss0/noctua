---
title: About FilePickerInput
description: The conceptual role of FilePickerInput in Noctua.
sidebar:
  label: FilePickerInput
  order: 3
---

`FilePickerInput` is a single-path filesystem browser. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when the user needs to discover or navigate the filesystem rather than recall a path exactly.

## How to think about it

The picker makes selection convenient but does not turn selection into validation. The application still decides whether the path is usable.

File fields represent paths, not file contents or filesystem policy. They preserve exactly where the user says something is.

## Illustration

```dart
FilePickerInput(label: 'output directory')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
