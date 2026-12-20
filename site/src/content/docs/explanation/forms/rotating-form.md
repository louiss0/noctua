---
title: About RotatingForm
description: The runtime workflow of independent named form bodies.
---

`RotatingForm` presents multiple named bodies in the same shell, exactly one at a time. Those bodies are not steps in one larger form. They are independent workflows sharing screen space and navigation chrome, so committing a switch discards the outgoing body's state.

![Terminal recording of a rotating form discarding the typed answer “Ada” after the user switches to another named body and returns.](/assets/forms/rotating-form-destructive-switch.gif)

:::tip[What to notice]
`Ada` is typed in Profile, the user switches to Notifications, and returning to Profile recreates that body with its `Ada Lovelace` placeholder rather than the typed answer. The important moment is the return trip: rotation did not preserve the outgoing work.
:::

## Ownership: only the active body is mounted

When a `RotatingForm` mounts, it validates its fixed sequence of `FieldSet` objects, selects `initialIndex` (default `0`; later changes after mount are ignored), and mounts only that active body. Its fields register with the `FormController` (owned internally unless you pass `controller`), and the first field takes focus. Because inactive field sets are unmounted, `controller` only ever coordinates the active body; the other names exist only as name actions in the name strip.

Editing feels like a small self-contained form. The focused field owns its answer, `Tab` and `Shift+Tab` traverse the active body and name strip, and Submit captures only the active body's values.

Form-level defaults come from `structureTheme`, `width`, `layout`, and `submitLabel`. Each `FieldSet` may override those—and supply a body-only `theme`—so switching field sets can resize and rearrange the navigation shell while keeping the shell itself on the outer ambient color theme.

## Color themes

Supply the shell-wide ambient color theme through `NoctermApp(theme:)` or a `TuiTheme` ancestor. Use `FieldSet(theme:)` when one independent workflow's active body needs its own color context:

```dart
NoctermApp(
  theme: kanagawaWave,
  child: RotatingForm(
    onSuccess: (submission) => null,
    fieldSets: [
      const FieldSet(
        name: 'Profile',
        children: [TextInput(label: 'display name')],
      ),
      FieldSet(
        name: 'Danger zone',
        theme: rosePine,
        children: const [ConfirmField(label: 'wipe cache')],
      ),
    ],
  ),
)
```

The override recolors only the active body; the name strip and navigation shell keep the outer ambient theme. A body theme can identify a workflow, but it does not change rotation's destructive state reset. See [Themes](/explanation/themes/) for the certified theme list and scoping rules.

## Overflow scrolling: per-body viewport with reset on switch

If the active body fits, `RotatingForm` renders it unchanged. If it is taller than the available height, the form clips it in a scrollable body region with a vertical scrollbar, uses focus-following scroll to keep the focused control visible, and pins the shell-provided Submit action at the bottom. Mouse-wheel scrolling works at any time, and navigation mode supports `PageUp`, `PageDown`, `Home`, and `End`.

Every committed switch resets vertical scroll to the top, matching the incoming body's fresh editing state.

:::caution[Pinned Submit exceptions]
Pinned Submit applies only to the shell-provided action: a `FieldSet` with `ownsSubmitAction` set to `true` keeps its custom submit button inside the scrollable body. In very short terminals where chrome, one body row, and the pinned submit region cannot all fit, the body row wins.
:::

## Navigation: names are the rotation actions

Every visible name in the name strip is an independently focusable name action. `Tab` and `Shift+Tab` move through those names just like fields and Submit. `Enter`, `Space`, or a click commits that name, while activating the already-active name does nothing. There are no Previous or Next buttons because the names themselves are the complete set of rotation actions.

Arrow keys do not maintain a separate highlight in the name strip. That keeps destructive switching deliberate: the user commits a named action instead of accidentally browsing into a state reset.

When a switch commits, the outgoing field set unmounts and its editing state is discarded. The incoming field set mounts fresh from its configuration, its initial values seed new field state, and focus moves to its first field.

Each committed transition fires `onFormChanged` with a `RotatingFormChange` (never for the initial field set). There is no imperative rotation API; after mount, rotation stays user-controlled unless `rotationEnabled` is `false`, which keeps the names visible but prevents switching. Independently, the form's submission pipeline prevents committed rotation while validation or success processing is busy, because switching would destroy the answers being processed.

In navigation mode (`navigationChord`, `vimNavigation`), structural movement rotates between field sets whenever rotation is enabled and the pipeline is not busy. Pressing `F1` opens component-owned generated help while the active body stays mounted. Help shows the active mounted field set only and keeps the fixed warning that switching field sets discards the outgoing state; a field constructor's `explanation` adds application-specific prose after the built-in explanation.

## Submission: the active body is the unit

Submit (`submitLabel`, default `'Submit'`, or the active set's `FieldSet.submitLabel`, unless suppressed by `ownsSubmitAction`) reads the mounted active body and captures a `RotatingFormSubmission` carrying `formName`, `formIndex`, and the fixed label-keyed `values`. Inactive bodies are unmounted and contribute nothing.

That submission is passed first to the outer form's optional `validate` callback and then, only after validation succeeds, to `onSuccess`. While validation or processing is busy, committed rotation is locked automatically; answers in the active body stay editable, but duplicate Submit activations are ignored. After work returns to editing, rotation becomes available again. A destructive switch afterwards resets all pipeline feedback along with the outgoing field set's state.

That identity is essential. Two independent workflows can reuse the same field labels because they are never merged into one map, so the consuming application needs to know which workflow produced the submission before interpreting it.

Returning to a previous name never restores the old attempt. It starts that workflow again from its initial state.

## Choosing rotation

The name strip expresses identity, not progress. It resembles a selector among peer workflows more than a wizard progress bar: it does not say the user is on step two of five, and it does not imply that later names are locked until earlier ones finish.

Because `PaginatedForm` and `RotatingForm` share `FieldSet`, the same configuration works in either container while the container decides what movement means: a retained step in pagination, or an independent disposable body in rotation.

Rotation fits situations such as a settings hub, operations console, or command workspace where several compact workflows are peers. It is a poor fit for checkout, onboarding, setup wizards, or any process whose final result depends on answers collected across stages. Those tasks need retained state and one aggregate submission, which is exactly what `PaginatedForm` provides.

:::tip[Rule of thumb]
If switching away should feel like leaving one task to do another, rotation is appropriate. If it should feel like going backward or forward inside the same task, use `PaginatedForm` instead.
:::

## The capture uses this exact form

The capture uses a settings workspace presentation scenario with the `oxocarbon` certified ambient color theme. This is the same form construction used by the generator; only the key sending, pumping, and recording machinery is omitted.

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

## Step-by-step setup

### 1. Define independent named `FieldSet` bodies

Each `FieldSet` represents its own standalone workflow:

```dart
const workflows = [
  FieldSet(
    name: 'Profile',
    children: [
      TextInput(label: 'display name', placeholder: 'Ada Lovelace', width: 32),
    ],
  ),
  FieldSet(
    name: 'Notifications',
    children: [
      SwitchField(label: 'email notifications', initialValue: true),
      SwitchField(label: 'push notifications'),
    ],
  ),
];
```

### 2. Mount them in `RotatingForm`

Handle the active body's `RotatingFormSubmission` in `onSuccess`, and optionally observe switches with `onFormChanged`:

```dart
RotatingForm(
  structureTheme: RotatingFormStructureTheme.cardShell,
  initialIndex: 0,
  onFormChanged: (change) {
    // Called after each committed switch: change.activeName, change.activeIndex
  },
  onSuccess: (submission) {
    // submission.formName, submission.formIndex, submission.values
    return null;
  },
  fieldSets: workflows,
)
```

### 3. Switching resets the outgoing body; Submit captures only the active one

```text
Active: Profile                           After switching to Notifications
╭─ [ Profile ]  Notifications ──────╮     ╭─ Profile  [ Notifications ] ────╮
│ > display name                    │     │ > email notifications           │
│   ┌─────────────────────────────┐ │     │   [on ] email notifications     │
│   │ Ada                         │ │     │   push notifications            │
│   └─────────────────────────────┘ │     │   [off] push notifications      │
│                        [ Submit ] │     │                      [ Submit ] │
╰───────────────────────────────────╯     ╰─────────────────────────────────╯
          activate "Notifications" ──────────►              │
          (Profile unmounts; 'Ada' is discarded)            ▼  onSuccess
                                             RotatingFormSubmission(
                                               formName: 'Notifications',
                                               formIndex: 1,
                                               values: {
                                                 'email notifications': true,
                                                 'push notifications': false,
                                               },
                                             )
```
