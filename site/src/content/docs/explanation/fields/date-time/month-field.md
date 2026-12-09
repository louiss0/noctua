---
title: About MonthField
description: The conceptual role of MonthField in Noctua.
sidebar:
  label: MonthField
  order: 2
---

`MonthField` is a segmented input for a calendar year and month. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it for billing periods, report months, expiration months, and other values where day precision would be false precision.

## How to think about it

Month is intentionally narrower than Date. It answers a different question.

Date and time fields construct zoneless civil values through segments. They preserve partial entry and avoid pretending that civil time is a timestamp.

## Illustration

```dart
MonthField(label: 'billing month')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
