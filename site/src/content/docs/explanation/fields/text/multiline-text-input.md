---
title: About MultilineTextInput
description: The conceptual role of MultilineTextInput in Noctua.
sidebar:
  label: MultilineTextInput
  order: 2
---

![MultilineTextInput example](/assets/fields/multiline-text-input.png)

`MultilineTextInput` is the exact-text editing model extended across lines. It exists for answers whose structure is part of their meaning: descriptions, release notes, commit messages, instructions, or any text where a line break is content rather than decoration.

Imagine a release single form. The user reaches `release notes`, writes a summary, presses Enter to separate a second point, and expects that newline to belong to the answer. The field makes that expectation safe.

## What it expresses

The answer is the exact current multiline `String`. Embedded newlines, indentation, blank lines, punctuation, unfinished prose, and empty input are preserved. As with single-line text, an empty editor submits `''`, not `null`.

The line structure is not normalized into a list or collapsed into a single sentence. The application receives the text as the user composed it and decides whether the content is acceptable.

## How it behaves in a single form

Tab and Shift+Tab move through the single form's participants. While the multiline editor is focused, printable keys insert text and Backspace deletes it. Plain Enter inserts a newline at the cursor instead of activating Submit. This is the central keyboard distinction between multiline and single-line text.

The default editor has room for three lines. When `maxLines` is set, Enter does not create lines beyond that cap. When `maxLines` is `null`, the editor is allowed to grow without a fixed line cap. F1 opens generated help, where the field appears as `multiline text` and Enter is described as newline insertion.

## Optional suggestions

`MultilineTextInput` accepts the same `suggestions` parameter as `TextInput`. Suggestions remain assistance rather than a constraint, and accepting a highlighted suggestion replaces the whole current multiline answer with that suggestion's insertion value. Labels are therefore prefix-matched against the whole current answer. They are most useful for choosing a complete canned answer before composing custom text; the inserted `value` may itself contain newlines.

When no suggestion is highlighted, plain Enter still inserts a newline. Arrow keys only move into the suggestion list when vertical cursor movement cannot continue in that direction, or after the list already has a highlight; interior Arrow Up and Arrow Down movement remains text editing. Escape dismisses the list. This preserves the multiline editor's ordinary cursor behavior while keeping suggestion navigation keyboard-accessible.

## How its features are accessed

A minimal form usage needs only the label:

```dart
SingleForm(
  onSuccess: (values) => null,
  children: const [
    MultilineTextInput(label: 'release notes'),
  ],
)
```

`initialValue` can seed multi-line content. The newline characters become part of the initial editing state, after which the field owns subsequent edits:

```dart
MultilineTextInput(
  label: 'release notes',
  initialValue: 'Initial release\nAdded terminal forms',
)
```

`placeholder`, `width`, and `maxLines` shape the visible editing surface without changing the answer type:

```dart
MultilineTextInput(
  label: 'release notes',
  placeholder: 'Describe what changed...',
  width: 56,
  maxLines: 5,
)
```

For an unrestricted editing model, `maxLines` can explicitly be `null`:

```dart
MultilineTextInput(
  label: 'maintainer notes',
  maxLines: null,
)
```

Optional suggestions can offer complete reusable answers or canned text. As with single-line input, `value` may differ from the visible label:

```dart
MultilineTextInput(
  label: 'closing note',
  suggestions: const [
    TextSuggestion(label: 'No further action'),
    TextSuggestion(label: 'Needs follow-up', value: 'follow-up required'),
  ],
)
```

Inside a `SingleForm`, `standaloneFocused` is ignored because the form controller owns focus.

## What Submit emits

Submit reads the current editor state once and emits it as a `String` under the field label:

```dart
// If the label is 'release notes':
values['release notes'] // type: String, including embedded newlines
```

The form does not require the text to be complete, non-empty, or within an application-specific length limit. Those judgments remain with the consuming application after submission.
