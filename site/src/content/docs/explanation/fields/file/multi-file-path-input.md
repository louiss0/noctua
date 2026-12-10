---
title: About MultiFilePathInput
description: The conceptual role of MultiFilePathInput in Noctua.
sidebar:
  label: MultiFilePathInput
  order: 2
---

`MultiFilePathInput` is the typed multi-path editing model: a draft editor plus a growing list. The user composes one path at a time and commits each draft into an ordered collection.

Imagine an asset-pipeline single form. The user focuses `input files`, types `assets/logo.png`, presses Enter to commit it, types a second path, and watches the list grow. The draft and the committed list are distinct states with distinct keys.

## What it expresses

The answer is a `List<FilePathValue>` of the committed paths, in the order the user committed them. Duplicate paths are deduplicated order-preservingly: committing a path already in the list does not create a second entry. An empty list is the answer when nothing has been committed.

As with the single typed path, paths are verbatim text: never resolved, never checked against the filesystem. `expectedKind` on each value records the configured selection kind without enforcing it.

## How it behaves in a single form

The control is one focus stop in Tab traversal. Printable keys edit the draft. Enter commits a non-empty draft into the list and clears the draft. Ctrl+U clears only the in-progress draft—the committed list is untouched. Backspace on an empty draft removes the most recently committed path, giving the user a way to unwind the list without retyping.

F1 identifies the control as `multi file path` and lists these keys, so the draft-versus-list boundary is visible in generated help.

## How its features are accessed

A minimal usage supplies the label:

```dart
SingleForm(
  onSubmit: (values) {},
  children: const [
    MultiFilePathInput(label: 'input files'),
  ],
)
```

`initialValues` seeds committed paths, `selectionKind` records intent, and `width` shapes the draft editor:

```dart
MultiFilePathInput(
  label: 'asset directories',
  initialValues: const ['assets', 'static'],
  selectionKind: FileSelectionKind.directory,
  width: 48,
)
```

Inside a `SingleForm`, `standaloneFocused` is ignored.

## What Submit emits

Submit emits the ordered list of committed path values under the label:

```dart
// If the label is 'input files':
final answer = values['input files'] as List<FilePathValue>;
answer.map((v) => v.path); // e.g. ['assets/logo.png', 'assets/icon.png']
```

An unsubmitted draft does not appear in the answer—only committed paths. The draft is intermediate editing state, which is exactly why the editing model distinguishes it from the list.
