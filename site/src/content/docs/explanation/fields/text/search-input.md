---
title: About SearchInput
description: The conceptual role of SearchInput in Noctua.
sidebar:
  label: SearchInput
  order: 3
---

`SearchInput` is a single-line control shaped around search-style editing. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when users repeatedly type, clear, and replace query text. Its interaction emphasizes quick correction and clearing rather than semantic validation.

## How to think about it

A search box is still text input. It does not know what makes a query valid; it preserves the query so the application can interpret it.

Text fields preserve the act of typing. They are appropriate when exact characters, partial input, or free expression matter more than immediate domain correctness.

## Illustration

```dart
SearchInput(label: 'search packages')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
