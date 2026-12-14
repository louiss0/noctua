---
title: About SingleFilePickerField
description: The conceptual role of SingleFilePickerField in Noctua.
sidebar:
  label: SingleFilePickerField
  order: 3
---

![SingleFilePickerField example](/assets/fields/single-file-picker-field.png)

`SingleFilePickerField` is the filesystem-discovery editing model. Instead of asking the user to transcribe a path from memory, it renders a navigable listing of real directories and lets the user walk the filesystem to a selection.

Imagine an import single form. The user focuses `input file`, sees entries of the current directory, opens a subdirectory, highlights a file, and selects it. The answer is a path that demonstrably existed where the user navigated—quite different from typed input, where the path is merely claimed.

## What it expresses

The answer is a `FilePathValue` for the selected entry, or `null` before anything is selected. Because selection happens against the live listing, the path is real at selection time—but the field still never loads file contents, and `expectedKind` records intent rather than guaranteeing permanence. Files can be moved or deleted after selection; validation of what the application requires remains its own responsibility.

`selectionKind` shapes what may be selected: files, directories, or anything. Non-selectable entries can still be opened for navigation when they are directories.

## How it behaves in a single form

The picker is one focus stop in Tab traversal, showing up to `maxEntries` directory entries at a time. Up and Down move through the listing. Enter opens a directory or selects a selectable file. Space selects the highlighted entry. Backspace or Left opens the parent directory.

F1 identifies the control by its selection kind and lists the navigation keys, making the browsing model discoverable without leaving the form.

## How its features are accessed

A minimal usage starts browsing at the current directory:

```dart
SingleForm(
  onSuccess: (values) => null,
  children: const [
    SingleFilePickerField(label: 'input file'),
  ],
)
```

`startDirectory` chooses where navigation begins, `selectionKind` constrains what may be selected, `maxEntries` sizes the visible listing, and `initialValue` seeds a selection:

```dart
SingleFilePickerField(
  label: 'project directory',
  startDirectory: '.',
  selectionKind: FileSelectionKind.directory,
  maxEntries: 7,
  width: 52,
)
```

Inside a `SingleForm`, `standaloneFocused` is ignored.

## What Submit emits

Submit emits a `FilePathValue` or `null` under the label:

```dart
// If the label is 'input file':
final answer = values['input file'] as FilePathValue?;
answer?.path; // the navigated-to path
```

Picking expresses what the user found in the filesystem rather than what they merely typed.
