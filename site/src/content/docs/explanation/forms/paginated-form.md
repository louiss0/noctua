---
title: About PaginatedForm
description: The runtime workflow of an ordered, state-retaining form sequence.
---

`PaginatedForm` presents one field set at a time in a fixed order. Its workflow is built around a promise: moving between steps changes visibility, but it does not destroy answers.

![Terminal recording of a paginated form preserving the typed answer “Ada” after the user advances to the next field set and returns.](/assets/forms/paginated-form-state-retention.gif)

*What to notice: `Ada` is typed on Welcome, the user advances to Workspace, and the answer is still present after returning to Welcome. The important moment is the return trip: pagination changed visibility without discarding state.*

## Ownership: every field set stays mounted

When a `PaginatedForm` mounts, it validates the sequence of field-set names and validates field labels across the whole form. Every field set is mounted, not only the first one.

This mounting strategy is what makes state retention real. Fields in inactive field sets are zero-sized, clipped, invisible, and unreachable during traversal, but their component state still exists. Their current answers remain registered with the controller.

The form therefore owns one continuous editing session spread across several visible steps. The user is not leaving one form and entering another when they activate Next or Back.

## Navigation: movement changes visibility only

The form begins on its active field set, normally the first one. Only participants belonging to that field set — plus form-level actions — participate in focus traversal. The user edits the visible fields exactly as those fields define editing.

The primary action is Next until the final field set. Activating it advances the active index by one. That transition does not validate, submit, clear, transform, or copy answers. It only changes which mounted field set is visible and focusable.

Back is unavailable on the first field set. On later field sets, activating it moves one step backward. Because the earlier field set was never unmounted, the user returns to the same answers and editing state rather than a recreated copy. This is the central workflow difference between pagination and rotation.

Tab and Shift+Tab traverse only participants reachable in the active field set and the available actions. If application code or validation feedback reveals a field on another field set, the controller can activate that field set and focus the field.

## Submission: one aggregate snapshot

On the final field set, the primary action becomes Submit. Activating it reads a snapshot of every registered field in every field set, including field sets the user never visited.

The result is one fixed `Map<String, Object?>` for the whole form. Initial values and unanswered states are part of that result because all fields remained mounted and registered for the form's lifetime.

The paginated form does not decide whether the user was allowed to skip a step or submit partial input. It emits the complete snapshot and leaves judgment to the application. Validation runs only when Submit is activated on the final field set — never on Back or Next. When the application's `validate` callback reports an issue, feedback can reveal the field set containing an invalid field, focus that field, preserve the user's answers, and let the user correct the problem before submitting again.

## The capture uses this exact form

The capture uses a workspace onboarding presentation scenario with the `rosePine` certified ambient color theme. This is the same form construction used by the generator; only the key sending, pumping, and recording machinery is omitted.

```dart
TuiTheme(
  data: certified.rosePine,
  child: PaginatedForm(
    onSuccess: (values) => null,
    fieldSets: const [
      FieldSet(
        name: 'Welcome',
        children: [
          TextInput(
            label: 'display name',
            placeholder: 'Ada Lovelace',
            width: 34,
          ),
        ],
      ),
      FieldSet(
        name: 'Workspace',
        children: [
          TextInput(label: 'team name', placeholder: 'night owls', width: 34),
        ],
      ),
      FieldSet(
        name: 'Consent',
        children: [CheckboxField(label: 'share anonymous usage data')],
      ),
    ],
  ),
)
```

The visual presentation can change. The behavioral promise cannot: as long as the same paginated form remains mounted, moving away from a field set does not erase its answers.
