---
title: About MultilineTextInput
description: The conceptual role of MultilineTextInput in Noctua.
sidebar:
  label: MultilineTextInput
  order: 2
---

`MultilineTextInput` is a text control for answers that naturally span multiple lines. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it for descriptions, notes, messages, and other input where a newline is content rather than activation. Plain Enter inserts a newline instead of submitting or navigating.

## How to think about it

The important idea is ownership of Enter. In a multiline field, editing wins because the user is composing text, not activating a control.

Text fields preserve the act of typing. They are appropriate when exact characters, partial input, or free expression matter more than immediate domain correctness.

## Illustration

```dart
MultilineTextInput(label: 'release notes')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
