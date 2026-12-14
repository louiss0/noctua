---
title: About DecimalInput
---

![decimal input example](/assets/fields/decimal-input.png)
# About DecimalInput

`DecimalInput` is the numeric field for canonical ASCII decimal text.

## What it expresses

The component owns structural editing or adjustment only. It does not decide whether a number is required, meaningful, or allowed by an application domain.

## What Submit emits

Submit emits a finite `double` when complete, otherwise `null`. The value is stored under the field label in the form's label-keyed map.

```dart
SingleForm(
  onSuccess: (values) => null,
  children: const [
    DecimalInput(label: 'quantity'),
  ],
)
```

`IntegerInput` and `DecimalInput` reject text that cannot fit their canonical ASCII numeric grammar. Blank or incomplete input emits `null`. `IntegerField` and `DecimalField` are non-text typed controls; optional bounds clamp adjustment and an optional track can render bounded position.
