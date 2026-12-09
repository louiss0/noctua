---
title: About MultiFilePathInput
description: The conceptual role of MultiFilePathInput in Noctua.
sidebar:
  label: MultiFilePathInput
  order: 2
---

`MultiFilePathInput` is a typed input for an ordered list of filesystem paths. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when several paths are known or pasted and their order can matter. Entries are accumulated as exact path strings.

## How to think about it

Ordering is part of the answer. That matters for batch inputs, attachments, fallbacks, and ordered processing.

File fields represent paths, not file contents or filesystem policy. They preserve exactly where the user says something is.

## Illustration

```dart
MultiFilePathInput(label: 'input files')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
