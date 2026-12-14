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

The answer is `String?`: exactly one of the two configured words, or `null` for unanswered. The default words come from the public `YesNo` enum's `.name` values: `YesNo.yes.name` is `'yes'` and `YesNo.no.name` is `'no'`. The enum value itself is never submitted; only its `.name` string supplies the default wording.

The application chooses the two visible and emitted words with `affirmativeWord` and `negativeWord`. Because the exact words are submitted data, the control is appropriate for consent, confirmation, and binary decisions whose language belongs to the domain: `approve`/`reject`, `delete`/`keep`, `publish`/`hold`, and similar pairs.

## How it behaves in a single form

The control is one focus stop in Tab traversal, displayed as adjacent word cells. Left and Right move the highlight between them. Enter or Space commits the highlighted word. When the two words have distinct first letters, typing either first letter answers directly without moving a highlight first.

Ctrl+U clears the answer back to `null`, restoring the unanswered state. F1 identifies the control as `confirm` and lists these keys, including the direct-letter shortcut.

## How its features are accessed

A minimal form usage supplies the question as the label:

```dart
SingleForm(
  onSuccess: (values) => null,
  children: [
    ConfirmField(label: 'proceed with deletion'),
  ],
)
```

`initialValue` seeds a starting answer. The seed must exactly match one of the configured words. When the application wants the question genuinely open, it simply omits the seed and the control starts as `null`:

```dart
ConfirmField(
  label: 'overwrite existing file',
  initialValue: 'no',
)
```

`affirmativeWord` and `negativeWord` choose both the visible language and the exact emitted values:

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
values['visibility'] // 'public', 'private', or null
```

Choosing the affirmative word emits that exact word; choosing the negative word emits that exact word. The application decides what `null` means in context: it might block submission, treat it as the negative response, or ask again. The field's job is only to preserve the unanswered state and emit the chosen word verbatim.

:::tip[Use YesNo names for default-word conditions]
When you keep the default words, use the enum names in application conditions instead of hard-coding `'yes'` or `'no'`:

```dart
final answer = values['proceed with deletion'];

if (answer == YesNo.yes.name) {
  deleteFile();
} else if (answer == YesNo.no.name) {
  keepFile();
} else {
  askAgain();
}
```

If you customize `affirmativeWord` or `negativeWord`, compare against those configured words instead; the enum only names the default words.
:::
