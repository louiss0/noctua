---
title: About SearchInput
description: The conceptual role of SearchInput in Noctua.
sidebar:
  label: SearchInput
  order: 3
---

`SearchInput` is exact free text with a search-shaped editing affordance. It is appropriate when a single form needs a query, filter, or pattern whose precise characters matter but whose usefulness often depends on being easy to clear and replace.

Imagine a package-browser setup form. The user focuses `filter`, types `status:open`, realizes the query should be restarted, and clears it without carefully selecting and deleting every character.

## What it expresses

The answer is the exact current `String`. Search input does not parse operators, validate query syntax, tokenize words, or decide whether the search matched anything. `status:open` is simply the text the user wrote.

That restraint matters because search languages are application-specific. One application may treat `:` as structured syntax; another may treat it as ordinary text. The field expresses the query as entered and leaves interpretation to the consumer.

## How it behaves in a single form

Within a `SingleForm`, Tab and Shift+Tab move focus to and away from the search editor. Printable keys insert text and Backspace deletes it. Plain Enter is consumed by the single-line editor rather than activating Submit.

The component-specific affordance is Ctrl+U: it clears the entire current search text and places the cursor at the start. This makes the control feel like a query box without changing its answer model. F1 opens generated help, where the field appears as `search text` and Ctrl+U is listed.

## How its features are accessed

The basic form usage is deliberately small:

```dart
SingleForm(
  onSubmit: (values) {},
  children: const [
    SearchInput(label: 'filter'),
  ],
)
```

`initialValue` seeds a starting query, while `placeholder` can communicate the query language or expected shape while the field is empty:

```dart
SearchInput(
  label: 'filter',
  initialValue: 'status:open',
  placeholder: 'Search packages...',
)
```

`width` gives a longer query room to breathe in the terminal:

```dart
SearchInput(
  label: 'filter',
  width: 50,
)
```

These features shape editing and presentation only. The application still decides whether the query is valid and what it searches. `standaloneFocused` is ignored inside a form because focus belongs to the form controller.

## What Submit emits

Submit emits the exact query as a `String` under the field label:

```dart
// If the label is 'filter':
values['filter'] // type: String
```

Clearing the field with Ctrl+U means the submitted value is `''`. It does not become `null`, and it does not mean “no filter was ever shown.” If that distinction matters, the application must model it in its own validation or state.
