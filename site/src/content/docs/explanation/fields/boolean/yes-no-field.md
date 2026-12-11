---
title: About YesNoField
description: The conceptual role of YesNoField in Noctua.
sidebar:
  label: YesNoField
  order: 3
---

![YesNoField example](/assets/fields/yes-no-field.png)

`YesNoField` is the nullable confirmation editing model. It exists for questions where "the user never answered" is meaningfully different from both yes and no.

Imagine a destructive-action confirmation in a single form. The user reaches `proceed with deletion`. If the form submits `null`, the application knows the user did not engage with the question—very different from an explicit no. A strict boolean cannot express that distinction.

## What it expresses

The answer is `bool?`: `true` for yes, `false` for no, or `null` for unanswered. The tri-state is the whole point. Where `CheckboxField` treats unchecked as a real answer, `YesNoField` treats silence as evidence that the question was never decided.

This makes the control appropriate for consent, confirmation, and any question whose default the application refuses to presume.

## How it behaves in a single form

The control is one focus stop in Tab traversal, displayed as adjacent `Yes` and `No` cells. Left and Right move the highlight between them. Enter or Space commits the highlighted answer. Typing `Y` or `N` answers directly without moving a highlight first.

Ctrl+U clears the answer back to `null`, restoring the unanswered state. F1 identifies the control as `yes/no` and lists these keys, including the direct-letter shortcut.

## How its features are accessed

A minimal form usage supplies the question as the label:

```dart
SingleForm(
  onSubmit: (values) {},
  children: const [
    YesNoField(label: 'proceed with deletion'),
  ],
)
```

`initialValue` seeds a starting answer. When the application wants the question genuinely open, it simply omits the seed and the control starts as `null`:

```dart
YesNoField(
  label: 'overwrite existing file',
  initialValue: false,
)
```

`yesLabel` and `noLabel` rename the two cells when yes/no is not the natural language of the question, without changing the boolean semantics:

```dart
YesNoField(
  label: 'visibility',
  yesLabel: 'Public',
  noLabel: 'Private',
)
```

Inside a `SingleForm`, `standaloneFocused` is ignored.

## What Submit emits

Submit emits `bool?` under the label:

```dart
// If the label is 'proceed with deletion':
values['proceed with deletion'] // type: bool? — true, false, or null
```

The application decides what `null` means in context: it might block submission, treat it as no, or ask again. The field's job is only to preserve the distinction honestly.
