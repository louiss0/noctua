---
title: About YesNoField
description: The conceptual role of YesNoField in Noctua.
sidebar:
  label: YesNoField
  order: 3
---

`YesNoField` is a nullable affirmative/negative control. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when the user must explicitly decide yes or no and null meaningfully represents no answer yet.

## How to think about it

Yes/no input is about intent. False means the user answered negatively; null means they have not committed.

Boolean fields are small but opinionated: some represent definite state, while yes/no input can preserve the difference between negative intent and no answer.

## Illustration

```dart
YesNoField(label: 'delete backup')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
