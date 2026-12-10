---
title: About FilePathInput
description: The conceptual role of FilePathInput in Noctua.
sidebar:
  label: FilePathInput
  order: 1
---

`FilePathInput` is the typed file path editing model. The user writes a path as text, and the field carries it exactly as written—never loading the file, never resolving the path, never correcting separators.

Imagine a build-configuration single form. The user focuses `config file` and types `config/noctua.yaml`. Whether that file exists, is readable, or is really a file at all is the application's concern; the field's concern is fidelity.

## What it expresses

The answer is a `FilePathValue` wrapping the exact path string, or `null` when the text is empty. Empty means unanswered; non-empty text is emitted verbatim, including unfinished or malformed input. `FilePathValue.expectedKind` records what the application intended—file, directory, or anything—but nothing is enforced: the field never inspects the filesystem.

This separation keeps a typed path honest. The user may be describing a file that does not exist yet, on a machine the form is not running on.

## How it behaves in a single form

The field is one focus stop in Tab traversal. Printable keys insert text, Backspace deletes it, and Ctrl+U clears the whole path. Plain Enter is consumed by the single-line editor rather than activating Submit.

F1 identifies the control as `file path` and lists Ctrl+U, so the clearing affordance is discoverable in the running form.

## How its features are accessed

A minimal usage supplies the label:

```dart
SingleForm(
  onSubmit: (values) {},
  children: const [
    FilePathInput(label: 'config file'),
  ],
)
```

`initialValue` seeds path text, `selectionKind` records the intended entity kind in the answer, and `width` shapes the editing surface:

```dart
FilePathInput(
  label: 'output directory',
  initialValue: 'build/',
  selectionKind: FileSelectionKind.directory,
  width: 48,
)
```

Inside a `SingleForm`, `standaloneFocused` is ignored.

## What Submit emits

Submit emits a `FilePathValue` or `null` under the label:

```dart
// If the label is 'config file':
final answer = values['config file'] as FilePathValue?;
answer?.path; // exact text, e.g. 'config/noctua.yaml'
answer?.expectedKind; // the configured selectionKind
```

If the user should browse the filesystem instead of typing, `FilePickerInput` expresses that different editing model.
