---
title: About SingleForm
description: The runtime workflow of a form with one continuous body.
---

`SingleForm` presents every child in one continuous body. There are no steps and no body switching: fields mount together, share one focus order, and contribute to one fixed submission map.

![Terminal recording of a single form keeping the release name, maintainer email, and release-notes checkbox visible together while focus traverses them and reaches Submit.](/assets/forms/single-form-continuous-editing.gif)

:::tip[What to notice]
`Ada` is typed as the release name, `ada@x.dev` is typed as the maintainer email, and the release-notes checkbox is toggled inside one shared session. Continuity means one mounted editing session rather than moving between separate steps or bodies.
:::

## Ownership: one continuous editing session

When a `SingleForm` mounts, it checks that field labels are unique and mounts its children together. Each stateful field creates its own editing state from its initial value; after mount, the field—not the parent configuration—owns the current answer.

Fields and focusable actions register with a `FormController` in deterministic order. Omit `controller` to let the form manage its own, or pass one to read live snapshots and drive focus from outside. Registration connects each label to a live value reader without copying answers into the controller, and the first registered participant starts with focus.

Continuity does not require every child to fit on screen at once. It means one mounted editing session, one focus order, and one submission context.

Shell chrome and spacing are shaped with `title`, `width`, `structureTheme`, and `layout`.

## Color themes

`SingleForm` is color-blind and has no per-form color parameter. Choose a certified ambient color theme in the consuming application and supply it through `NoctermApp(theme:)` or a `TuiTheme` ancestor:

```dart
NoctermApp(
  theme: tokyoNight,
  child: SingleForm(
    onSuccess: (values) => null,
    children: const [TextInput(label: 'release name')],
  ),
)
```

The structural theme chooses arrangement while the ambient color theme chooses colors. See [Themes](/explanation/themes/) for the certified theme list and scoping rules.

## Overflow scrolling: keeping large bodies operable

When the inline body fits the terminal height, `SingleForm` renders it unchanged. When the body is taller than the available space, the form clips it in a scrollable body region with a one-cell vertical scrollbar, starts at the top, and pins the shell-provided Submit action at the bottom. Horizontal centering stays intact, while vertical alignment from `layout` applies only when the body fits.

Focus-following scroll adjusts just enough to keep the focused field or action visible as focus moves, the terminal resizes, or content changes height. Mouse-wheel scrolling works at any time.

:::caution[Overflow boundaries]
In very short terminals where chrome, one body row, and the pinned submit region cannot all fit, the body row wins. Vertical flex children are outside the scrollable-body contract.
:::

## Navigation: focus traversal, modal navigation, and help

The focused field owns its editing keys: a text field edits text, a choice control picks options, a numeric field adjusts its value, and so on. The form does not intercept ordinary editing input or judge the answer being produced. Blank, incomplete, or domain-invalid input stays as the field exposes it.

`Tab` moves focus forward through focusable fields and actions in registration order, and `Shift+Tab` moves backward, wrapping at both ends. Because a single form has no structural target, there is no Back or Next action and no hidden field set.

Modal navigation (`navigationChord`, `vimNavigation`) and `F1` generated help work the same way as in every form. Generated help is component-owned: each field explains its own behavior, restrictions, and keys, and a field constructor's `explanation` adds application-specific prose after the built-in explanation. The surface wraps to the available width, scrolls vertically, and opens at the focused field's entry. Arrows still move focus in navigation mode, while `PageUp`, `PageDown`, `Home`, and `End` scroll an overflowing body.

## Submission: one fixed aggregate snapshot

The form's Submit action (renamed with `submitLabel`, default `'Submit'`) participates in focus traversal. Activating it with `Enter` or `Space` asks the controller for a snapshot.

The controller reads every registered field's current value at that moment and places it in a label-keyed `Map<String, Object?>`. The map is fixed when Submit is activated and becomes the form's one submission for that attempt. Collection values are defensively copied where applicable, so later editing cannot mutate the artifact the application received.

`SingleForm` owns the coordination of that submission but not its meaning. It passes the fixed map to the application's optional `validate` callback, which returns a `ValidationSuccess` or `ValidationFailure` verdict. Only after validation succeeds does the form invoke the required `onSuccess` callback, which performs the application's side effect and may return a success message. The form shows progress, validation issues with focus actions where available, operational errors (with Retry only for retryable success-handler failures), optional Cancel, and the success message near its Submit action—or in a form-registered live `FormReview` that sets `showsSubmissionStatus`. It does not close itself or move to another screen. Meanwhile, the fields still own their live state and stay editable; only the captured submission is fixed.

The visual presentation can change. The behavioral promise cannot: as long as the same single form stays mounted, its children share one continuous editing session and one aggregate submission pipeline.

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

## Step-by-step setup

### 1. Define the fields and labels

Choose each field's `label` first—those strings become the keys in the submitted map:

```dart
const fields = [
  TextInput(label: 'release name', placeholder: 'aurora', width: 32),
  CheckboxField(label: 'publish release notes'),
];
```

### 2. Mount them in `SingleForm`

Pass the fields as `children` and handle the fixed map in `onSuccess`:

```dart
SingleForm(
  title: 'Release publishing',
  submitLabel: 'Publish',
  structureTheme: SingleFormStructureTheme.cardShell,
  onSuccess: (values) {
    // values: {'release name': 'v1.2.0', 'publish release notes': true}
    return null;
  },
  children: fields,
)
```

### 3. What renders and what `onSuccess` receives

```text
╭─ Release publishing ──────────────────╮
│ > release name                        │
│   ┌────────────────────────────────┐  │
│   │ v1.2.0                         │  │
│   └────────────────────────────────┘  │
│                                       │
│   publish release notes               │
│   [x] checked                         │
│                                       │
│                          [ Publish ]  │
╰───────────────────────────────────────╯
                 │
                 ▼  onSuccess
  {
    'release name': 'v1.2.0',
    'publish release notes': true,
  }
```
