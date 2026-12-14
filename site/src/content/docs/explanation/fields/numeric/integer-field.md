---
title: About IntegerField
---

![integer field example](/assets/fields/integer-field.png)
# About IntegerField

`IntegerField` is the numeric field for a bounded or unbounded integer control.

## What it expresses

The component owns structural editing or adjustment only. It does not decide whether a number is required, meaningful, or allowed by an application domain.

## What Submit emits

Submit emits an `int`. The value is stored under the field label in the form's label-keyed map.

```dart
SingleForm(
  onSuccess: (values) => null,
  children: const [
    IntegerField(label: 'quantity'),
  ],
)
```

`IntegerInput` and `DecimalInput` reject text that cannot fit their canonical ASCII numeric grammar. Blank or incomplete input emits `null`. `IntegerField` and `DecimalField` are non-text typed controls; optional bounds clamp adjustment and an optional track can render bounded position.
