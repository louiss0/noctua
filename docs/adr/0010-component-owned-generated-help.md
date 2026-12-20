# Component-owned generated help

Status: accepted

## Context

Generated form help used to be a form-assembled reference. Consuming
applications supplied `leadingHelpSections`, `trailingHelpSections`, and
label-keyed `fieldHelpHints` on every form container and on the shared
interaction shell, while fields only exposed a free-form `description` and a
`keyHelp` list. That had three consequences:

- Help was inconsistent across applications because the same catalog field
  could be documented differently, or not at all, by each form.
- Component knowledge lived apart from the component that understands its
  interaction, so built-in restrictions (ranges, capacities, picker scope,
  transfer semantics, reset behavior) were not visible unless an application
  restated them.
- Applications could invent arbitrary help menus, which made generated help
  unpredictable and weakened Noctua's component-owned model.

The surface itself also truncated content: lines were capped at two lines
with ellipsis, it always opened at the top, and it could not reflow or
re-anchor on resize.

## Decision

Generated help is a fixed, responsive, component-owned surface.

- **One canonical help contract.** `FormFieldHelp` is an immutable value
  object carrying exactly one explanatory prose value and an ordered list of
  `FormKeyHelp` rows. `FormFieldState.fieldHelp` is the single dynamic hook.
  The standalone `keyHelp` and `description` hooks are removed; `FormKeyHelp`
  remains as the row type.
- **Fixed slots.** Each field entry renders a heading from the field label
  and control kind, followed by exactly two slots: Explanation and Keys.
  Empty slots are omitted rather than rendered as blank headings.
- **Application prose is an explanation, not a menu.** `StatefulFormField`
  gains an optional constructor-level `explanation` that every catalog field
  passes through. It is trimmed, blank is treated as absent, and it is
  composed after the component's built-in explanation as one prose block. It
  never controls section order, styling, or layout.
- **Host customization is removed.** `leadingHelpSections`,
  `trailingHelpSections`, `fieldHelpHints`, and the public `FormHelpSection`
  value type are removed from all form containers and the interaction shell.
  Inline `FieldHelpText` remains because it is visible body content, not
  generated-help customization.
- **Built-in explanations.** Every catalog family explains its own behavior
  and restrictions: text (editing, suggestions, multiline, masking, exact
  answer), boolean and confirmation (toggling, words, unanswered state,
  reset), choice and filter choice (single/multiple selection, filtering,
  clearing, picker-state keys), numeric inputs and controls (typing, stepping,
  increments, ranges, answer shape), date/time (segments, adjustment,
  structural rejection, completeness), file pickers (directory movement,
  selection, entry scope, parent navigation, single vs multiple answers),
  color input and palette (channels, palette movement, answer shape), and
  transfer fields (membership, batch marks, targeting, drag, reset, capacity,
  modal draft). State-dependent controls return current-state keys first,
  followed by other-state keys.
- **Safe fallback and override.** A custom field that does not override
  `fieldHelp` receives a fallback entry generated from its registered label
  and `controlKind`, with any constructor `explanation` composed after it. A
  custom field may override `fieldHelp` to describe an unusual editing model
  through the same fixed slots.
- **Stable snapshot.** Help content is captured once when `F1` is pressed.
  Resize may reflow the snapshot, but live control state is not re-read while
  the same surface remains open.
- **Order and grouping.** Field entries come first, followed by fixed
  form-shell reference material (modes and traversal, traversal, scrolling,
  submission, pagination, rotating destructive switching, help dismissal).
  Single forms show one flat list; paginated forms group every mounted field
  under its field set in configured order; rotating forms show the active
  mounted field set only and keep the destructive-switch warning.
- **Responsive single-column surface.** The surface wraps prose to the
  allocated width without ellipsizing long content, uses the available
  height, scrolls vertically when needed, and pins the Close action so it
  remains reachable. It uses the existing ASCII-aware separators and action
  treatment and ambient semantic color roles rather than a separate theme.
- **Anchored interaction.** Each field entry is addressable. On open, the
  focused field's entry heading is aligned near the top of the viewport and
  clamped naturally at the end; with no focused field (for example an action
  is focused) help opens at the top. Resize or allocated-region changes
  recompute wrapping and re-reveal the original focused field target while it
  remains present. Reopening recomputes the target from then-current focus.
- **No new navigation.** There is no field-jumping chord, search, table of
  contents, or nested navigation mode inside help. Existing close and scroll
  keys, mouse wheel, and the Close action continue to work. Standalone fields
  do not host their own `F1` surface.

## Considered options

- **Keep host sections and add component defaults**: rejected because two
  competing seams keep help application-dependent and let applications
  recreate custom menus.
- **Structured/rich field help (multiple sections, styling)**: rejected
  because it recreates arbitrary help menus inside the component contract;
  one prose slot plus ordered key rows is enough to describe any catalog
  control honestly.
- **Separate `description` and `keyHelp` hooks plus a new object**: rejected
  because they are competing contracts; a single `fieldHelp` getter keeps
  the contract canonical and lets state-dependent controls return
  current-first keys.
- **Fixed-width centered help panel or multi-column layout**: rejected in
  favor of a single-column responsive surface that uses the whole allocated
  region and stays legible in narrow terminals.
- **Anchor by scroll offset or keep the old truncated lines**: rejected
  because wrapped heights change with width; anchoring by entry geometry
  after layout keeps the focused entry visible across resizes.

## Consequences

- The change is breaking and is released as `2.0.0`.
- Consuming applications that supplied host help sections or hints migrate to
  constructor-level `explanation` values on their fields.
- Custom field authors implement `fieldHelp` (or rely on the fallback) instead
  of `description`/`keyHelp`.
- Validation, submission shape and timing, answer ownership, focus traversal
  outside help, paginated state retention, and rotating destructive switching
  are unchanged.
- `FormFieldView` exposes `fieldHelp` instead of `description` and `keyHelp`;
  `FormController.registerField` accepts a `fieldHelp` reader instead of
  `description` and `keyHelp` readers.
