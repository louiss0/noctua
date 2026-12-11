---
title: About SuggestedTextInput
description: The conceptual role of SuggestedTextInput in Noctua.
sidebar:
  label: SuggestedTextInput
  order: 8
---

![SuggestedTextInput example](/assets/fields/suggested-text-input.png)

`SuggestedTextInput` is free text with guided completion. It sits between a plain text field and a closed choice control: the application can offer useful answers, but the user is still allowed to write something the application did not anticipate.

Imagine an environment-setup single form. The user types `us` in `region`, sees `US East` and `US West`, highlights one, and presses Enter. The suggestion accelerates input without turning the field into a select.

## What it expresses

The answer is the exact current `String`, whether it came from typing, accepting a suggestion, or editing after acceptance. A `TextSuggestion` can have separate display and insertion text, but once inserted the result is still plain text. The answer does not remember which suggestion produced it.

This is the key difference from a choice field. Suggestions are assistance, not constraints. The application cannot infer that the answer belongs to a closed set merely because the control offered hints.

## How it behaves in a single form

Tab and Shift+Tab move through the form. While the field is focused, matching suggestion labels appear beneath the editor. Matching is prefix-based against the visible label. Printable keys edit the text, Backspace deletes it, and plain Enter is otherwise consumed by the single-line editor.

Arrow Down and Arrow Up move or reopen the suggestion highlight. Enter accepts a highlighted suggestion by replacing the text with the suggestion's insertion value. Escape dismisses the visible list without changing the typed answer; typing again or using an arrow can bring matching suggestions back. If no suggestion is highlighted, Enter does not submit the form.

F1 identifies the control as `suggested text` and lists the suggestion keys. The feature is therefore discoverable inside the running single form rather than hidden in API documentation.

## How its features are accessed

The basic form usage can omit suggestions, although the component becomes most meaningful when the application supplies them:

```dart
SingleForm(
  onSubmit: (values) {},
  children: const [
    SuggestedTextInput(label: 'region'),
  ],
)
```

`TextSuggestion(label:)` controls what the user sees and matches. `TextSuggestion(value:)` supplies different insertion text when accepted:

```dart
SuggestedTextInput(
  label: 'region',
  suggestions: [
    TextSuggestion(label: 'US East', value: 'us-east-1'),
    TextSuggestion(label: 'EU West', value: 'eu-west-1'),
  ],
)
```

`initialValue`, `placeholder`, and `width` shape the editor without converting it into a closed choice:

```dart
SuggestedTextInput(
  label: 'owning team',
  initialValue: 'platform',
  placeholder: 'Start typing a team',
  width: 46,
)
```

Because accepted suggestions can still be edited, `value` is insertion assistance rather than a typed application object. `standaloneFocused` is ignored inside a form.

## What Submit emits

Submit emits the final exact text as a `String` under the label:

```dart
// If the label is 'region':
values['region'] // type: String
```

The value may equal a suggestion's insertion text, may be an edited version of it, or may match no suggestion at all. If the application requires a closed set, a choice field expresses that requirement more honestly.
