---
title: About SingleForm
description: The runtime workflow of a form with one continuous body.
---

`SingleForm` presents every child in one continuous body. Its workflow has no page changes or body switching: fields mount, the user edits them, focus traverses the visible participants, and Submit emits one fixed label-keyed map.

## 1. The form mounts

When a `SingleForm` mounts, it checks that field labels are unique and then mounts its children together. Each stateful field creates its own editing state. Initial values are copied into that state as seeds; after mount, the field — not the parent configuration — owns the current answer.

Fields and focusable actions register with the form's `FormController` in deterministic order. Registration connects each label to a live value reader without copying the field's answer into the controller. The first registered participant initially receives form focus.

```dart
SingleForm(
  onSubmit: (values) {},
  children: const [
    TextInput(label: 'name'),
    EmailInput(label: 'email'),
  ],
)
```

## 2. The user edits the visible fields

Every field remains visible in the same body. The focused field interprets its own editing keys: a text field edits text, a choice control moves or selects options, a stepper adjusts its number, and so on.

The form does not intercept ordinary editing input and does not inspect the answer being produced. Partial, malformed, blank, or semantically invalid input is preserved according to the field's own answer model.

## 3. Focus traverses the form

Tab moves focus forward through the currently focusable fields and actions in registration order. Shift+Tab moves backward. Traversal wraps at the ends.

This is the only navigation workflow in a single form. There is no structural target to reveal and no hidden body whose state must be considered. The user can move directly between related answers and compare them before submitting.

## 4. Submit is activated

The form's Submit action is part of traversal. When the focused action is activated with Enter or Space, the form asks the controller for a snapshot.

The controller reads every registered field's current value at that moment and places it in a label-keyed `Map<String, Object?>`. The map is fixed before it is passed to `onSubmit`. Collection values are defensively copied where applicable, so later editing cannot mutate the artifact the application received.

## 5. The application decides what happens next

`SingleForm` does not close itself, validate the map, save the values, or move to another screen. It calls the application's `onSubmit` callback and remains under the application's control.

The application may accept the values, reject them, run an operation, display errors, or use `SubmissionWorkflow` to coordinate validation and recovery. Meanwhile, the fields still own their live state; only the emitted snapshot is fixed.
