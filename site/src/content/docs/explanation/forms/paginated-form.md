---
title: About PaginatedForm
description: The runtime workflow of an ordered, state-retaining form sequence.
---

`PaginatedForm` presents one field set at a time in a fixed order. Its workflow is built around a promise: moving between steps changes visibility, but it does not destroy answers.

![Terminal recording of a paginated form preserving the typed answer “Ada” after the user advances to the next field set and returns.](/assets/forms/paginated-form-state-retention.gif)

:::tip[What to notice]
`Ada` is typed on Welcome, the user advances to Workspace, and the answer is still present after returning to Welcome. The important moment is the return trip: pagination changed visibility without discarding state.
:::

## Ownership: every field set stays mounted

When a `PaginatedForm` mounts, it checks that every `FieldSet` has a unique, non-empty name and that field labels are unique across the whole form. Every field set mounts up front, not only the first one.

That mounting strategy is what makes state retention real. Inactive field sets are zero-sized, clipped, invisible, and skipped during traversal, yet their field state stays alive and registered with the `FormController` (owned internally unless you pass `controller`). Moving between steps never leaves the form; it only changes which step is visible.

Form-level defaults come from `width`, `structureTheme`, and `layout`. A `FieldSet` can override any of those—plus `submitLabel` and `theme`—for its own step. Two rules keep the shell steady: `FieldSet.theme` wraps only the active body while the pagination shell keeps the outer ambient color theme, and action alignment inside `FieldSet.layout` is ignored so the Back/Next/Submit row never jumps between steps.

## Color themes

Supply the form-wide ambient color theme through `NoctermApp(theme:)` or a `TuiTheme` ancestor. Use `FieldSet(theme:)` only when one step's body needs a different color context:

```dart
NoctermApp(
  theme: tokyoNight,
  child: PaginatedForm(
    onSuccess: (values) => null,
    fieldSets: [
      const FieldSet(
        name: 'Account',
        children: [TextInput(label: 'account name')],
      ),
      FieldSet(
        name: 'Danger zone',
        theme: rosePine,
        children: const [ConfirmField(label: 'delete workspace')],
      ),
    ],
  ),
)
```

The override recolors the active step body only; Back, Next, Submit, progress metadata, and shell chrome keep the outer ambient theme. See [Themes](/explanation/themes/) for the certified theme list and scoping rules.

## Overflow scrolling: tall field sets remain operable

A fitting field set keeps its ordinary bounded-column layout. When the active field set is taller than the available body height, `PaginatedForm` clips it in a scrollable body region with a persistent vertical scrollbar and focus-following scroll, just like `SingleForm` and `RotatingForm`. Mouse-wheel scrolling works at any time; in navigation mode, `PageUp`, `PageDown`, `Home`, and `End` move through the body.

Back, Next, and shell-provided Submit already live in the pagination shell's action region, so they remain visible outside the scrollable body instead of moving into a separate pinned submit region. A final field set with `ownsSubmitAction` keeps its custom submit action inside the scrollable body.

Changing field sets starts vertical scroll at the top of the newly active body before focus-following scroll reveals the active participant. That reset does not discard answers: inactive field sets remain mounted and retain field state.

:::caution[Overflow boundaries]
Vertical flex children are outside the scrollable-body contract when the body overflows. Fitting bodies keep their ordinary bounded flex behavior.
:::

## Navigation: movement changes visibility only

The form opens on its first field set. Only fields in that active set—plus the form's navigation actions—participate in `Tab` and `Shift+Tab` traversal, and each visible field keeps its own editing keys.

Until the final step, the primary action is Next (`nextLabel`, default `'Next >'`), which advances the active index by one without validating, clearing, or copying answers. Back (`backLabel`, default `'< Back'`) is unavailable on the first step and moves one step backward on later steps. Because earlier field sets stayed mounted, returning brings back the exact answers and editing state the user left behind.

In navigation mode (`navigationChord`, `vimNavigation`), structural movement steps between field sets. `F1` opens component-owned generated help while the form stays mounted; field entries are grouped by field set in configured order, and a field constructor's `explanation` adds application-specific prose after the built-in explanation. When application code, a live `FormReview` with `fieldSetEditing`, or validation feedback targets a field on another step, the controller switches to that field set and focuses the field.

## Submission: one aggregate snapshot

On the final field set, the primary action becomes Submit (`submitLabel`, default `'Submit'`, or the active set's `FieldSet.submitLabel`). A [live review](/explanation/forms/live-reviews-and-fixed-receipts/) is registered separately with the form's `review` property; `PaginatedForm` appends it as a generated final `Review` step rather than accepting it in field-set children. If that review supplies `submitLabel`, or if a final `FieldSet` sets `ownsSubmitAction` to `true` for custom body-owned chrome, the shell hides its Submit button while keeping Back available.

Activating Submit reads every registered field across every field set, including steps the user never visited, and captures one fixed `Map<String, Object?>`. Initial values and unanswered fields are included because all field sets stayed mounted for the form's lifetime.

Validation runs only when Submit is activated on the final field set—never on Back or Next. The paginated form does not decide whether the user was allowed to skip a step or submit partial input; the application's `validate` callback makes that judgment. When validation reports an issue, feedback can reveal the field set containing an invalid field, focus that field, preserve the user's answers, and let the user correct the problem before submitting again.

The fixed snapshot then passes to `onSuccess` only after validation succeeds. Back and Next remain nondestructive navigation even while asynchronous validation or processing is pending, because the submission itself is already fixed and every field set remains mounted.

The visual presentation can change. The behavioral promise cannot: as long as the same paginated form stays mounted, moving away from a field set never erases its answers.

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

## Step-by-step setup (two pages)

### 1. Split the fields into two `FieldSet` steps

Give each step a unique `name` and its direct `children`:

```dart
const steps = [
  FieldSet(
    name: 'Account',
    children: [
      TextInput(label: 'display name', placeholder: 'Ada Lovelace', width: 32),
    ],
  ),
  FieldSet(
    name: 'Confirm',
    children: [
      CheckboxField(label: 'share anonymous usage data'),
    ],
  ),
];
```

### 2. Pass both steps to `PaginatedForm`

Use `onSuccess` to receive the combined fixed map from both pages after validation succeeds:

```dart
PaginatedForm(
  structureTheme: PaginatedFormStructureTheme.cardShell,
  backLabel: '< Back',
  nextLabel: 'Next >',
  submitLabel: 'Finish',
  onSuccess: (values) {
    // values: {'display name': 'Ada', 'share anonymous usage data': true}
    return null;
  },
  fieldSets: steps,
)
```

### 3. How the two pages flow into one map

```text
Step 1 of 2 (Account)                    Step 2 of 2 (Confirm)
╭─ Account (1/2) ──────────────────╮     ╭─ Confirm (2/2) ──────────────────╮
│ > display name                   │     │ > share anonymous usage data     │
│   ┌────────────────────────────┐ │     │   [x] checked                    │
│   │ Ada                        │ │     │                                  │
│   └────────────────────────────┘ │     │                                  │
│                        [ Next > ]│     │  [ < Back ]          [ Finish ]  │
╰──────────────────────────────────╯     ╰──────────────────────────────────╯
         Next >  ───────────────────────────►            │
         ◄───────────────────────────  < Back            ▼  onSuccess
         (Account stays mounted; 'Ada' is kept)
                                           {
                                             'display name': 'Ada',
                                             'share anonymous usage data': true,
                                           }
```
