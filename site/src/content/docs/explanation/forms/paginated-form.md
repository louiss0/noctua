---
title: About PaginatedForm
description: The runtime workflow of an ordered, state-retaining form sequence.
---

`PaginatedForm` presents one field set at a time in a fixed order. Its workflow is built around a promise: moving between steps changes visibility, but it does not destroy answers.

## 1. The form mounts every field set

When a `PaginatedForm` mounts, it validates the sequence of field-set names and validates field labels across the whole form. Every field set is mounted, not only the first one.

This mounting strategy is what makes state retention real. Fields in inactive field sets are zero-sized, clipped, invisible, and unreachable during traversal, but their component state still exists. Their current answers remain registered with the controller.

```dart
PaginatedForm(
  onSubmit: (values) {},
  fieldSets: const [
    FieldSet(name: 'Profile', children: [TextInput(label: 'name')]),
    FieldSet(name: 'Contact', children: [EmailInput(label: 'email')]),
  ],
)
```

## 2. The active field set becomes the working context

The form begins on its active field set, normally the first one. Only participants belonging to that field set — plus form-level actions — participate in focus traversal.

The user edits the visible fields exactly as those fields define editing. The form does not inspect the answers. Work on later steps already exists as initial state, even though the user has not visited those steps.

## 3. Next moves forward without committing anything

The primary action is Next until the final field set. Activating it advances the active index by one.

That transition does not validate, submit, clear, transform, or copy answers. It only changes which mounted field set is visible and focusable. The outgoing fields keep their editing state because they remain mounted.

## 4. Back returns to preserved state

Back is unavailable on the first field set. On later field sets, activating it moves one step backward.

Because the earlier field set was never unmounted, the user returns to the same answers and editing state rather than a recreated copy. This is the central workflow difference between pagination and rotation.

## 5. Focus and help follow the active step

Tab and Shift+Tab traverse only participants reachable in the active field set and the available actions. If application code or validation feedback reveals a field on another field set, the controller can activate that field set and focus the field.

Generated help can describe the active form structure while the underlying form remains mounted. Structural navigation keys can move between steps without being interpreted as field editing input.

## 6. The final field set exposes Submit

On the final field set, the primary action becomes Submit. Activating it reads a snapshot of every registered field in every field set, including field sets the user never visited.

The result is one fixed `Map<String, Object?>` for the whole form. Initial values and unanswered states are part of that result because all fields remained mounted and registered for the form's lifetime.

## 7. The application decides whether the sequence is acceptable

The paginated form does not decide whether the user was allowed to skip a step or submit partial input. It emits the complete snapshot and leaves judgment to the application.

With `SubmissionWorkflow`, validation feedback can reveal the field set containing an invalid field, focus that field, preserve the user's answers, and let the user correct the problem before submitting again.
