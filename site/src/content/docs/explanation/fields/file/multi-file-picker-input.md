---
title: About MultiFilePickerInput
description: The conceptual role of MultiFilePickerInput in Noctua.
sidebar:
  label: MultiFilePickerInput
  order: 4
---

`MultiFilePickerInput` is the filesystem-discovery editing model for multiple selections. The user navigates real directories as in the single picker, but selections accumulate: entries can be toggled across directories until the set is complete.

Imagine a dataset-configuration single form. The user focuses `input files`, descends into one directory and selects two files, backs out, enters another directory, and selects a third. The selection set survives navigation because it belongs to the control, not to the listing currently on screen.

## What it expresses

The answer is a `List<FilePathValue>` of selected paths, or an empty list when nothing is selected. Each path was real where the user selected it, but the field still never loads contents, and validation of what the application needs—existence later, readability, count limits—remains application-owned.

`selectionKind` shapes what may be selected: files, directories, or anything. The selected state of entries is visible in the listing as the user moves around.

## How it behaves in a single form

The picker is one focus stop in Tab traversal, showing up to `maxEntries` entries at a time. Up and Down move through the listing. Enter opens a directory, or selects a file when files are selectable. Space toggles the highlighted selectable entry—this is the key difference from the single picker, because toggling is how a set is built. Backspace or Left opens the parent directory.

F1 lists the navigation and toggling keys, so users can discover how accumulation works inside the running form.

## How its features are accessed

A minimal usage starts browsing at the current directory:

```dart
SingleForm(
  onSubmit: (values) {},
  children: const [
    MultiFilePickerInput(label: 'input files'),
  ],
)
```

`startDirectory`, `selectionKind`, `maxEntries`, and `initialValues` shape where browsing begins, what may be selected, how much is visible, and what is pre-selected:

```dart
MultiFilePickerInput(
  label: 'source directories',
  startDirectory: '.',
  selectionKind: FileSelectionKind.directory,
  maxEntries: 7,
  width: 52,
)
```

Inside a `SingleForm`, `standaloneFocused` is ignored.

## What Submit emits

Submit emits the list of selected path values under the label:

```dart
// If the label is 'input files':
final answer = values['input files'] as List<FilePathValue>;
answer.map((v) => v.path); // the selected paths
```

The pair of multi file controls mirrors the pair of single ones: `MultiFilePathInput` accumulates what the user claims; `MultiFilePickerInput` accumulates what the user found.
