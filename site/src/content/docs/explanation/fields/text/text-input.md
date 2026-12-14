---
title: About TextInput
description: The conceptual role of TextInput in Noctua.
sidebar:
  label: TextInput
  order: 1
---

![TextInput example](/assets/fields/text-input.png)

`TextInput` is Noctua's plain exact-text editing model. It is the field to imagine when a single form needs the user's characters as written, not a number, choice, path, color, or typed interpretation.

Imagine a project-setup single form. The user tabs to `project name`, types a working title, corrects it, and later submits the form. The important promise is fidelity: the field does not clean up, complete, validate, or reinterpret the text.

## What it expresses

The answer is the exact current `String`. Whitespace, punctuation, capitalization, leading zeroes, unfinished words, and empty input all survive exactly as text. An empty answer is therefore `''`, not `null`; the user was presented with a text control and the text currently contains no characters.

This fidelity is deliberate. The field cannot know whether spaces are meaningful, whether a project name may be blank, or whether a partial word is an error. It preserves the evidence of editing so the consuming application can apply its own rules.

## How it behaves in a single form

In a `SingleForm`, Tab and Shift+Tab move focus through the fields and Submit action. When `TextInput` is focused, printable keys insert text and the ordinary text-editing keys move or delete within the editor. Backspace deletes text. Plain Enter is consumed by the single-line editor: it neither inserts a newline nor activates Submit.

Because the control is single-line, pasted text containing a newline or carriage return is rejected rather than being flattened into a different value. The visible label remains the same label that will be used as the submission key. Pressing F1 opens the form's generated help, where the field appears as `text` together with its editing keys.

## Optional suggestions

`TextInput` can receive application-supplied `TextSuggestion` values through `suggestions`. Suggestions are assistance, not a hidden choice constraint: matching labels appear beneath the focused editor, but the user may still submit arbitrary unmatched text.

Labels are prefix-matched against the current text. Arrow Up and Arrow Down move the highlight, plain Enter accepts a highlighted suggestion, and Escape dismisses the list until the text changes or an arrow key reopens it. Accepting a suggestion replaces the current text with the suggestion's insertion value. A `TextSuggestion` may display one label while inserting a different application value.

When suggestions are configured, F1 lists these keys. They do not change the answer type or impose validity; the submitted value is still the exact current `String`.

## How its features are accessed

The smallest form usage gives the field its identity and lets the rest default:

```dart
SingleForm(
  onSuccess: (values) => null,
  children: const [
    TextInput(label: 'project name'),
  ],
)
```

`initialValue` seeds the field's independently owned state. It is a starting point for editing, not a live binding that continues to control the answer:

```dart
TextInput(
  label: 'project name',
  initialValue: 'noctua',
)
```

`placeholder` is visible only while the editor is empty, and `width` shapes how much terminal space the editor occupies. Neither changes the type or meaning of the answer:

```dart
TextInput(
  label: 'project name',
  placeholder: 'lowercase package name',
  width: 32,
)
```

`suggestions` supplies optional completion hints. The visible label is the text matched against input; `value` is optional replacement text used when the suggestion is accepted:

```dart
TextInput(
  label: 'region',
  suggestions: const [
    TextSuggestion(label: 'US East', value: 'us-east-1'),
    TextSuggestion(label: 'EU West', value: 'eu-west-1'),
  ],
)
```

`standaloneFocused` is not part of the single-form model. Inside a form, the form controller decides which participant is focused.

## What Submit emits

When the user activates Submit, the form reads the field once and places the exact string in the label-keyed map:

```dart
// If the label is 'project name':
values['project name'] // type: String
```

The emitted value may be empty, malformed for the application's purpose, or different from what the placeholder suggested. That is not a failure of the field. It is the accurate input artifact that application-owned validation receives.
