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

The controller reads every registered field's current value at that moment and places it in a label-keyed `Map<String, Object?>`. The map is fixed when Submit is activated and becomes the form's one submission for that attempt. Collection values are defensively copied where applicable, so later editing cannot mutate the artifact the application received.

`SingleForm` owns the coordination of that submission but not its meaning. It passes the fixed map to the application's optional `validate` callback, which returns a `ValidationSuccess` or `ValidationFailure` verdict, and then to the required `onSuccess` callback, which performs the application's side effect and may return a success message. The form shows progress, validation issues with focus actions, operational errors with Retry, optional Cancel, and the success message near its Submit action. It does not close itself or move to another screen. Meanwhile, the fields still own their live state and stay editable; only the captured submission is fixed.

## The capture uses this exact form

The capture uses a release publishing presentation scenario with the `tokyoNight` certified ambient color theme. This is the same form construction used by the generator; only the key sending, pumping, and recording machinery is omitted.

```dart
TuiTheme(
  data: certified.tokyoNight,
  child: SingleForm(
    onSuccess: (values) => null,
    children: const [
      TextInput(label: 'release name', placeholder: 'aurora', width: 34),
      TextInput(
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
