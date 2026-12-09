---
title: About LocalDateTimeField
description: The conceptual role of LocalDateTimeField in Noctua.
sidebar:
  label: LocalDateTimeField
  order: 5
---

`LocalDateTimeField` is a segmented input for a zoneless date and time pairing. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when an answer needs both calendar date and clock time but should not yet claim an offset or UTC instant.

## How to think about it

LocalDateTime is still civil time. The application decides later which zone or offset interprets it.

Date and time fields construct zoneless civil values through segments. They preserve partial entry and avoid pretending that civil time is a timestamp.

## Illustration

```dart
LocalDateTimeField(label: 'appointment')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
