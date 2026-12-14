---
title: About RotatingForm
description: The runtime workflow of independent named form bodies.
---

`RotatingForm` presents multiple named bodies in the same shell, exactly one at a time. Those bodies are not steps in one larger form. They are independent workflows sharing screen space and navigation chrome, so committing a switch discards the outgoing body's state.

![Terminal recording of a rotating form discarding the typed answer “Ada” after the user switches to another named body and returns.](/assets/forms/rotating-form-destructive-switch.gif)

*What to notice: `Ada` is typed in Profile, the user switches to Notifications, and returning to Profile recreates that body with its `Ada Lovelace` placeholder rather than the typed answer. The important moment is the return trip: rotation did not preserve the outgoing work.*

## Ownership: only the active body is mounted

The rotating form validates its fixed sequence, selects `initialIndex`, and mounts only that active field set. Its fields register with the controller, and the first field receives focus when registration completes. The other named field sets are represented as name actions but are not mounted as editing state.

Editing behaves like a small self-contained form. The focused field owns its answer, Tab and Shift+Tab traverse the active body's fields and actions, and Submit would emit only this active body's values.

The inactive names are contexts the user can move to; they are not hidden steps retaining answers.

## Navigation: names are the rotation actions

Every visible name in the strip is an independently focusable action. Tab and Shift+Tab move through those names just as they move through fields and Submit. Enter or Space commits the focused name; clicking a name commits it directly. There are no Previous or Next rotation buttons because the names themselves are the complete set of rotation actions.

Arrow keys do not create a separate selection highlight in the strip. This keeps destructive context switching explicit: the user commits a named action rather than accidentally browsing into a state reset.

When a switch is committed, the outgoing field set is unmounted. Its field components unregister and their editing state is discarded. The incoming field set is then mounted from its configuration, its initial values seed new field state, and focus moves to its first field.

The form reports the committed transition through `onFormChanged`. There is no imperative application API for rotating; after mount, rotation is user-controlled unless the form is configured with rotation disabled.

## Submission: the active body is the unit

Submit reads the currently mounted active body and emits a `RotatingFormSubmission` containing the active field set's name, index, and fixed label-keyed values. Because inactive bodies are unmounted, they contribute nothing to the snapshot. While that submission is being validated or processed, committed rotation is locked; answers in the active body stay editable. A destructive switch afterwards discards any feedback scoped to the outgoing field set.

That extra identity is essential. Two independent workflows can contain the same labels because they are not aggregated into one shared namespace. The consuming application needs to know which workflow produced the map before it can interpret the values.

Returning to a previous name does not restore the old attempt. It starts that named workflow again from its initial state.

## The capture uses this exact form

The capture uses a settings hub presentation scenario with the `oxocarbon` certified ambient color theme. This is the same form construction used by the generator; only the key sending, pumping, and recording machinery is omitted.

```dart
TuiTheme(
  data: certified.oxocarbon,
  child: RotatingForm(
    onSuccess: (submission) => null,
    fieldSets: const [
      FieldSet(
        name: 'Profile',
        children: [
          TextInput(
            label: 'display name',
            placeholder: 'Ada Lovelace',
            width: 34,
          ),
        ],
      ),
      FieldSet(
        name: 'Notifications',
        children: [
          SwitchField(label: 'email notifications', initialValue: true),
          SwitchField(label: 'push notifications'),
        ],
      ),
      FieldSet(
        name: 'Security',
        children: [PasswordInput(label: 'current passphrase', width: 34)],
      ),
    ],
  ),
)
```

## Choosing rotation

The name strip expresses identity, not progress. It resembles a selector among peer workflows more than a wizard progress indicator. It does not say that the user is on step two of five, and it does not imply that later names are locked until earlier names are complete.

Paginated and rotating forms both use `FieldSet` objects. The shared type is a convenience for configuration: children, name, width, layout, structure, submit labeling, and body color emphasis can be expressed once. The meaning still comes from the container. The same `FieldSet` configuration is a retained step when placed in a paginated form and an independent disposable body when placed in a rotating form.

Rotation fits situations such as a settings hub, operations console, or command workspace where several compact workflows are peers. It is a poor fit for checkout, onboarding, setup wizards, or any process whose final result depends on answers collected across stages. Those tasks need retained state and one aggregate submission, which is exactly what `PaginatedForm` provides.

The shortest test is this: if switching away should feel like leaving one task to do another, rotation is appropriate. If it should feel like going backward or forward inside the same task, it is not.
