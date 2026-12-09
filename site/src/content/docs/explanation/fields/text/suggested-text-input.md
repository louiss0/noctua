---
title: About SuggestedTextInput
description: The conceptual role of SuggestedTextInput in Noctua.
sidebar:
  label: SuggestedTextInput
  order: 8
---

`SuggestedTextInput` is a free-text control assisted by application-supplied suggestions. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when suggestions accelerate input but must not close the set of valid answers. The user can accept a suggestion or continue with unmatched text.

## How to think about it

This is the boundary between text and choice. If only configured values are acceptable, use a choice field; if suggestions are merely helpful, use this field.

Text fields preserve the act of typing. They are appropriate when exact characters, partial input, or free expression matter more than immediate domain correctness.

## Illustration

```dart
SuggestedTextInput(label: 'framework', suggestions: [TextSuggestion(label: 'Nocterm')])
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
