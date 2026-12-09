---
title: About WeekField
description: The conceptual role of WeekField in Noctua.
sidebar:
  label: WeekField
  order: 3
---

`WeekField` is a segmented input for an ISO week-numbering year and week. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it for planning and reporting systems that identify weeks rather than dates.

## How to think about it

ISO week identity is not merely a date with the day removed. It follows week-numbering rules.

Date and time fields construct zoneless civil values through segments. They preserve partial entry and avoid pretending that civil time is a timestamp.

## Illustration

```dart
WeekField(label: 'release week')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
