# Noctua

Reusable state-owned terminal field components and forms that emit label-keyed submission maps.

**Noctua** is Latin for *owl* — literally "night owl," the genus of typical owls, from *nox* ("night"). The name sits close to Nocterm, the terminal UI library it builds on, and keeps the light-and-dark theme identity that the earlier name Vesper was meant to highlight.

## Language

**Field component**:
A standalone class that presents one prompt/control, owns its editing and answer state, and exposes its current value.

**Editing model**:
The way a field component turns user interaction into its current answer: the control's keyboard behavior, intermediate editing state, commitment or cancellation boundaries, and the type, nullability, and shape of the answer exposed to a form.

**Structural input enforcement**:
The field-component responsibility for constraining input alphabet, grammar, completeness state, and answer shape so structurally malformed input cannot become a submission value. It is not validation: requiredness and domain acceptability remain consuming-application responsibilities.
_Avoid_: input validation, auto-correction

**Confirmation answer**:
A nullable binary decision whose affirmative and negative answers are the exact configured words emitted by the field. The unanswered state is distinct from either explicit answer.

**Text suggestion**:
An application-supplied free-text hint for an exact-text field. It is assistance rather than a choice constraint; the user may ignore it and submit unmatched text.
_Avoid_: autocomplete constraint, closed completion

**Label**:
The unique string that identifies a field component within a form, appears as the component's default visible label, and becomes its key in the submission map.

**Single form**:
A form that presents all of its field components together in one unpaginated body.

**Paginated form**:
A form that presents a fixed sequence of field sets one at a time while retaining the state of fields on inactive field sets.

**Rotating form**:
A form that switches among a fixed sequence of named field sets, mounting one independent single-form-like body at a time and discarding its state on every committed switch.

**Field set**:
One named, independently aggregated body of field components and presentation children. Field sets have unique nonblank names and may carry per-set overrides for submit label, structural theme, width, layout, and ambient color theme; a field set may also own its submit action (`ownsSubmitAction`), in which case the shell suppresses its own submit while that set is active. The same field set type is accepted by both paginated and rotating forms, with the container deciding what a set means — a step in a paginated form, an independent body in a rotating form.
_Avoid_: Page, entry

**Name strip**:
The rotating form's horizontal selector showing every field set name as a name action.

**Name action**:
One independently focusable and clickable field-set name in the rotating form's name strip. Enter, Space, or a click commits that named field set; activating the active field set's name is a no-op. There is no separate highlight or Previous/Next control.

**Submission map**:
The fixed label-keyed map captured when Submit is activated in a single or paginated form. It is the submission passed to `validate` and `onSuccess`.

**Submission**:
The fixed value a form captures when Submit is activated: a submission map for single and paginated forms, or a rotating-form submission for rotating forms. Validation and success handling receive the same submission object.

**Submission pipeline**:
The form-owned coordination of one submission: capture, the application's validation verdict, the application's success work, busy status, feedback, retry, and cancellation. Each form instance owns exactly one; it is not a public controller.
_Avoid_: submission workflow, workflow controller

**Validation verdict**:
The non-generic `ValidationSuccess` or `ValidationFailure` result the consuming application returns for a submission. It judges the submission and never transforms it.

**Operational error**:
An exception thrown by validation or success work, as opposed to a validation failure. Only success-work errors are retryable, and only while the submission is still current.

**Consuming application**:
The application embedding the form. It supplies the validation and success callbacks for the form's submission pipeline and owns validation rules, side effects, and acceptance or rejection behavior.

**Option**:
A possible answer in a choice field. It has a label shown to the user and an app-provided value that identifies the choice.

**Single choice**:
A field where at most one option can be selected.

**Multiple choice**:
A field where any number of options can be selected. Its answer preserves the order in which the user selected those options.

**Transfer field**:
A field where every configured option is a member of exactly one named transfer list. Its answer is the complete partition of values across those lists in configured option order; transferring changes membership only and is not an ordering operation. It is unanswered until meaningful interaction, even when initial membership is configured. Resetting the answer returns membership to the configured partition.
_Avoid_: drag-and-drop field, dual-list field

**Transfer option**:
A possible member of a transfer field, identified by an app-provided value and shown with a label. It may carry explanatory text and transferability.
_Avoid_: choice option

**Transfer list**:
One named membership group in a transfer field. Every transfer option belongs to exactly one transfer list at a time. It is domain state, not the visual pane that presents it.
_Avoid_: side, window

**Transferability**:
Whether a transfer option can change membership through item or batch transfer. Transferability does not constrain a whole-answer reset, which returns the field to unanswered null.
_Avoid_: disabled

**Batch mark**:
An ephemeral editing mark on a transferable option in a transfer field. Marks are global across transfer lists, survive list switches, target one destination list together, and are cleared when marked options transfer.
_Avoid_: selection

**Inline editing**:
A field editing model in which the control is manipulated directly where it is embedded in a form.
_Avoid_: simple appearance

**Modal editing surface**:
A temporary form-owned surface that fills the form's allocated region and edits one field while the underlying form remains mounted. Transfer-field modal editing uses a draft whose changes commit only through Done; Cancel or Escape discards them.
_Avoid_: popup, simple appearance

**Structural theme**:
The fixed arrangement of a form shell's chrome — header, controls, body region, and action placement. A structural theme carries no color palette or color-theme selection.

**ASCII skin**:
Immutable printable-ASCII glyph and control-border data for controls and form chrome. It specifies characters used for frames, dividers, control markers, progress, sliders, masks, tree branches, swatch markers, validation markers, action delimiters, and review chrome. An ASCII skin carries no color palette and does not by itself rearrange a structural theme; component-specific presentation changes are separate adaptations.
_Avoid_: glyph theme

**ASCII component treatment**:
A selective visual adaptation of a strong-fit field-component anatomy, such as numeric gauge chrome, segmented civil-value cells, picker tree rows, palette cells, or credential framing. A component treatment never owns field state, answer types, focus order, key behavior, validation, or submission semantics; weak or unsupported fits use neutral ASCII fallback.

**ASCII shell treatment**:
A selective visual adaptation of surrounding form or workflow chrome, such as paginated progress, navigation readouts, review document treatment, validation summaries, submission status, or existing-title branding. A shell treatment never converts one form container into another or changes structural target semantics.

**ASCII theme profile**:
The immutable composition of exactly one ASCII skin, zero or more ASCII component treatments, and zero or one ASCII shell treatment. Profiles are colorless visual configuration; duplicate component treatments and treatments with overlapping anatomy ownership are rejected.

**ASCII theme scope**:
The inherited composition boundary that exposes one ASCII theme profile to descendant field components, form shells, review surfaces, validation feedback, and workflow chrome. The nearest scope wins for its subtree. When no scope exists, rendering remains in Unicode compatibility mode.

**Neutral ASCII fallback**:
The ordinary strict-ASCII chrome used when a selective component or shell treatment has no honest fit for a component, orientation, form type, structural surface, or available width. The fallback comes from the profile's ASCII skin — Classic Plus by default, or the explicitly composed ordinary skin — rather than forcing a misleading metaphor.

**Width state**:
The horizontal extent chosen for a form shell: compact, wide, or full, meaning 60%, 80%, or 100% of the available screen width.

**Structural target**:
The unit moved through by structural navigation: a field set in a paginated or rotating form, and no target in a single form.

**Editing mode**:
The default form interaction mode in which the focused field or action keeps its ordinary keyboard behavior.

**Navigation mode**:
An explicit modal interaction state in which structural-movement and focus-traversal keys are captured by the form instead of being interpreted as field editing input.

**Generated help**:
A modal, form-specific help surface produced from fixed form-shell behavior and component-owned field help while the underlying form remains mounted. Forms arrange and present it; applications may supply field-specific explanatory facts only through the field component, never custom menus.

**Field explanation**:
The single explanatory prose slot in a field-help entry. It is composed by the field component from built-in control behavior or restrictions and any concise application-specific fact supplied for that field instance, and it never controls generated-help structure.
_Avoid_: field hint, custom help section

**Review**:
A composable presentation of the answers a form would submit, or of answers fixed by an earlier submission. Review presentation never takes ownership of field state. A live paginated review may use editable review presentation for answer correction, and any live review may host the form's submit action inside its body. At most one live review per form may opt in to hosting submission feedback.

**Review presentation**:
The closed presentation form used by a Review. Ordinary reviews use JSON review presentation or attrs review presentation; paginated form reviews additionally offer editable review presentation. Changing presentation never changes the submission map, field-state ownership, validation verdicts, or submission pipeline behavior.

**JSON review presentation**:
A Review presentation that renders answers as one indented JSON object in submission-map order. Null and empty answers keep their exact JSON meaning, sensitive answers remain masked, and known answer types use documented canonical representations.

**Attrs review presentation**:
A static Review presentation that renders answers as key-and-value attrs rows. Attrs presentation never makes rows focusable or actionable by itself.
_Avoid_: pretty mode, log style

**Editable review presentation**:
A paginated Review presentation that renders attrs rows as an interactive correction list grouped under field-set headings. Its rows are focusable review items; moving up or down through them wraps across field-set groups, activating a row jumps back to its source field, and a per-group Edit action jumps back to that field set.
_Avoid_: field-set editing mode, correction mode

**Reactive validation feedback**:
Application-owned validation feedback that updates after a submit-initiated failure as answers change, without calling `onSuccess` or accepting the submission by itself.

**Form layout**:
The arrangement of body padding, whole-body alignment, automatic child spacing, and action alignment shared by form structures. Form layout carries no color choices.

**Overflowing body**:
A form body whose natural height exceeds the height available inside its form structure.

**Scrollable body region**:
The portion of a form structure that clips an overflowing body and allows vertical movement through it.

**Pinned submit region**:
A structure-owned bottom action area that keeps the shell-provided submit action outside the scrollable body region.

**Focus-following scroll**:
The minimal automatic adjustment of a scrollable body region that keeps the focused field or action visible.

**Ambient color theme**:
The terminal-wide color palette (`TuiThemeData`) supplied by the consuming application. Structural themes reference its semantic color roles but carry no palette of their own. A field set may apply an ambient color theme to its active body only; the surrounding form shell always uses the outer ambient theme.

**Certified ambient color theme**:
An ambient color theme defined by this project that satisfies the project's contrast, color-vision, licensing, and visual-distinctness expectations.

**Compatibility ambient color theme**:
An ambient color theme inherited unchanged from Nocterm's built-in themes. It may be documented as a selectable option without being governed by the certified ambient color theme expectations.

**Canvas**:
The unpainted terminal area beneath a paginated form's structural elements. A structural theme never fills the canvas itself; elements drawn on it use the `background`/`onBackground` roles.

**Semantic color role**:
A named color on the ambient color theme (`TuiThemeData`) that a structural theme applies to a structural region or metadata element — for example `surface` for a filled panel, `outline` for a separator, or `primary`/`onPrimary` as a paired foreground/background for a filled accent region. Structural themes choose where roles are used; the ambient color theme decides what each role looks like.

**Presentation scenario**:
A realistic documentation or example situation that gives a component or form meaningful labels, options, sample input, and intent without changing its interaction or submission semantics.
_Avoid_: theme
