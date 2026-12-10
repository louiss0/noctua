---
title: About SingleForm
description: The runtime workflow of a form with one continuous body.
---

`SingleForm` presents every child in one continuous body. Its workflow has no structural movement or body switching: fields mount together, remain visible together, share one focus traversal, and contribute to one fixed submission map.

![Terminal recording of a single form keeping the release name, maintainer email, and release-notes checkbox visible together while focus traverses them and reaches Submit.](/assets/forms/single-form-continuous-editing.gif)

*What to notice: `Ada` is typed as the release name, `ada@x.dev` is typed as the maintainer email, and the release-notes checkbox is toggled without any field disappearing. The important fact is continuity: focus moves through one shared body rather than navigating between structural contexts.*

## Ownership: one continuous editing session

When a `SingleForm` mounts, it checks that field labels are unique and mounts its children together. Each stateful field creates its own editing state. Initial values are copied into that state as seeds; after mount, the field — not the parent configuration — owns the current answer.

Fields and focusable actions register with the form's `FormController` in deterministic order. Registration connects each label to a live value reader without copying the field's answer into the controller. The first registered participant initially receives form focus.

Because every child remains mounted and visible, there is no hidden state to reason about. The user can compare related answers directly, and the form can treat the whole body as one editing session.

## Navigation: focus traversal is the whole model

The focused field interprets its own editing keys: a text field edits text, a choice control moves or selects options, a stepper adjusts its number, and so on. The form does not intercept ordinary editing input and does not inspect the answer being produced. Partial, malformed, blank, or semantically invalid input is preserved according to the field's own answer model.

Tab moves focus forward through the currently focusable fields and actions in registration order. Shift+Tab moves backward. Traversal wraps at the ends.

This is the only navigation workflow in a single form. There is no Next or Back button, no structural target to reveal, and no hidden body whose state must be considered. Movement changes focus, not visibility or ownership.

## Submission: one fixed aggregate snapshot

The form's Submit action is part of traversal. When the focused action is activated with Enter or Space, the form asks the controller for a snapshot.

The controller reads every registered field's current value at that moment and places it in a label-keyed `Map<String, Object?>`. The map is fixed before it is passed to `onSubmit`. Collection values are defensively copied where applicable, so later editing cannot mutate the artifact the application received.

`SingleForm` does not close itself, validate the map, save the values, or move to another screen. It calls the application's `onSubmit` callback and remains under the application's control. The application may accept the values, reject them, run an operation, display errors, or use `SubmissionWorkflow` to coordinate validation and recovery. Meanwhile, the fields still own their live state; only the emitted snapshot is fixed.

## The capture uses this exact form

The capture uses a release publishing presentation scenario with the `tokyoNight` certified ambient color theme. This is the same form construction used by the generator; only the key sending, pumping, and recording machinery is omitted.

```dart
TuiTheme(
  data: certified.tokyoNight,
  child: SingleForm(
    onSubmit: (values) {},
    children: const [
      TextInput(label: 'release name', placeholder: 'aurora', width: 34),
      EmailInput(
        label: 'maintainer email',
        placeholder: 'you@example.com',
        width: 34,
      ),
      CheckboxField(label: 'publish release notes'),
    ],
  ),
)
```

The visual presentation can change. The behavioral promise cannot: as long as the same single form remains mounted, all of its children share one continuous visible editing session and one aggregate submission.
