---
title: About UrlInput
description: The conceptual role of UrlInput in Noctua.
sidebar:
  label: UrlInput
  order: 5
---

`UrlInput` is a semantic single-line control for URL-like text. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when a user is expected to enter a web address or URL-shaped value. The field preserves exactly what was typed so application validation can decide which URL forms are acceptable.

## How to think about it

A URL is more domain-specific than it appears. One application may require a scheme, another may accept a host name, and another may normalize later.

Text fields preserve the act of typing. They are appropriate when exact characters, partial input, or free expression matter more than immediate domain correctness.

## Illustration

```dart
UrlInput(label: 'documentation URL')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
