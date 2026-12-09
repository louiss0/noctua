---
title: About FilePathInput
description: The conceptual role of FilePathInput in Noctua.
sidebar:
  label: FilePathInput
  order: 1
---

`FilePathInput` is a single typed filesystem path input. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when users know, paste, or generate a path. The exact string is preserved inside a FilePathValue together with the expected entity kind.

## How to think about it

Typed path input favors precision. It does not prove existence, type, readability, or suitability for the operation.

File fields represent paths, not file contents or filesystem policy. They preserve exactly where the user says something is.

## Illustration

```dart
FilePathInput(label: 'config file')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
