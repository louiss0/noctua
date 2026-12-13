---
title: About ConfirmField
description: The conceptual role of ConfirmField in Noctua.
sidebar:
  label: ConfirmField
  order: 3
---

![ConfirmField example](/assets/fields/confirm-field.png)

`ConfirmField` is the nullable two-word confirmation editing model. It exists for questions where "the user never answered" is meaningfully different from either explicit response.

Imagine a destructive-action confirmation in a single form. The user reaches `proceed with deletion`. If the form submits `null`, the application knows the user did not engage with the question—very different from an explicit negative response. A strict boolean cannot express that distinction.

## What it expresses

The answer is `String?`: the exact affirmative word, the exact negative word, or `null` for unanswered. The defaults are `'Yes'` and `'No'`, but they are emitted as words rather than converted to booleans.

The application chooses the two words with `affirmativeWord` and `negativeWord`. Those words are both the visible choices and the exact submitted values. This makes the control appropriate for consent, confirmation, and binary decisions whose language belongs to the domain: `approve`/`reject`, `delete`/`keep`, `publish`/`hold`, and similar pairs.

## How it behaves in a single form

The control is one focus stop in Tab traversal, displayed as adjacent word cells. Left and Right move the highlight between them. Enter or Space commits the highlighted word. When the two words have distinct first letters, typing either first letter answers directly without moving a highlight first.

Ctrl+U clears the answer back to `null`, restoring the unanswered state. F1 identifies the control as `confirm` and lists these keys, including the direct-letter shortcut.

## How its features are accessed

A minimal form usage supplies the question as the label:

```dart
SingleForm(
  onSubmit: (values) {},
  children: [
    ConfirmField(label: 'proceed with deletion'),
  ],
)
```

`initialValue` seeds a starting answer, but it must exactly match one of the configured words. When the application wants the question genuinely open, it simply omits the seed and the control starts as `null`:

```dart
ConfirmField(
  label: 'overwrite existing file',
  initialValue: 'No',
)
```

`affirmativeWord` and `negativeWord` choose both the visible language and the submitted strings:

```dart
ConfirmField(
  label: 'visibility',
  affirmativeWord: 'public',
  negativeWord: 'private',
)
```

Inside a `SingleForm`, `standaloneFocused` is ignored.

## What Submit emits

Submit emits `String?` under the label:

```dart
// If the label is 'visibility':
values['visibility'] // 'public', 'private', or null in this example
```

The application decides what `null` means in context: it might block submission, treat it as the negative response, or ask again. The field's job is only to preserve the unanswered state and emit the chosen word exactly.
