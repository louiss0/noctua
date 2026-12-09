---
title: About DateField
description: The conceptual role of DateField in Noctua.
sidebar:
  label: DateField
  order: 1
---

`DateField` is a segmented input for a zoneless calendar date. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it for birthdays, deadlines, service dates, and other human calendar dates that are not inherently instants.

## How to think about it

A Date has year, month, and day but no offset or time zone. Applications add temporal context only when they need an instant.

Date and time fields construct zoneless civil values through segments. They preserve partial entry and avoid pretending that civil time is a timestamp.

## Illustration

```dart
DateField(label: 'start date')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
