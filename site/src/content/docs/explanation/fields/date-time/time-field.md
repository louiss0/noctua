---
title: About TimeField
description: The conceptual role of TimeField in Noctua.
sidebar:
  label: TimeField
  order: 4
---

`TimeField` is a segmented input for a zoneless time of day. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it for alarms, opening hours, schedules, and other clock times independent of a particular date or zone.

## How to think about it

A time of day is not a duration and not an instant. It becomes meaningful in a schedule or zone only when the application supplies that context.

Date and time fields construct zoneless civil values through segments. They preserve partial entry and avoid pretending that civil time is a timestamp.

## Illustration

```dart
TimeField(label: 'start time')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
