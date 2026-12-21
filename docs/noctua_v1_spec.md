# Noctua v1 specification

## 1. Goal

V1 provides:

1. reusable terminal field components built on Nocterm;
2. a **single form** that presents all of its field components together;
3. a **paginated form** that presents fixed pages one at a time; and
4. a **rotating form** that switches among multiple independent, named single-form-like bodies.

Both form kinds gather the current values of their sibling field components by label and emit those values as one map when the user activates Submit. The consuming application validates and acts on that map.

The same questionnaire should be demonstrable in a single form and in a paginated form.

V1 does not implement fieldsets, nested field grouping, a separate scrolling-form architecture, conditional pages, or dynamic page order. It is not a validation framework.

## 2. Field component contract

Every field component is a class that can be mounted and used on its own, without a form.

Each field component:

- owns its editing state and current answer state;
- has a required string **label**;
- uses that label as the key under which its value appears in a form emission;
- renders that label by default, so the map key is visible and understandable to the user;
- exposes its current value for aggregation without requiring the parent to mirror or control the value;
- may accept an initial value, but treats it as a seed rather than continuously controlled state;
- handles only its local editing keys and does not turn ordinary editing keys into form navigation or submission.

Labels are unique within a form. Duplicate labels are a configuration error because they cannot produce an unambiguous map.

A field component does not need a form to be useful. A standalone component may maintain and display its own state even when no aggregation or submission exists.

## 3. Form aggregation

A form is composition plus aggregation. It arranges sibling field components, keeps track of which components belong to it, and reads their current values when it needs a map.

The form does not own field values. It must not copy every edit into a parallel form-owned draft. Aggregation reads the values from the live component states.

When a map is materialized:

- each entry key is a field component label;
- each entry value is that component's current value;
- entries appear in deterministic form order;
- all registered fields are included, including fields on inactive pages of a paginated form;
- duplicate labels are rejected before aggregation.

The implementation may use an internal registry of label/value readers, but that registry is not a second owner of the values.

## 4. Submission emission

Submit is an explicit user action.

When Submit is activated, the form:

1. captures one fixed submission at that moment through its internal submission pipeline;
2. passes that submission to the consuming application's optional `validate` callback, which returns a non-generic `ValidationSuccess` or `ValidationFailure` verdict;
3. on success, passes the same submission object to the required `onSuccess` callback, which performs the application's side effect and may return a success message;
4. renders progress, validation issues, operational errors, retry, optional cancellation, and success feedback inside the form.

Validation rules, side effects, and closing behavior stay with the consuming application. Each form instance owns exactly one pipeline; it is not a public controller. Answers remain editable while validation or processing is pending, and duplicate Submit activations are ignored while busy. A validation failure keeps the form in editing mode and enables reactive correction feedback (`feedbackValidator`, falling back to `validate`) that never calls `onSuccess`. An exception from `validate` is an operational error without retry. An exception from `onSuccess` offers Retry with the same fixed submission until answers change. Supplying `onCancel` shows a Cancel action that logically invalidates in-flight work; arbitrary futures are not force-stopped, and generation checks discard stale completions. `validatingMessage` and `processingMessage` default to `Validating submission...` and `Processing submission...`. A null or blank success message produces no success chrome.

A live review is registered through the form's `review` property rather than supplied as a body child. The property accepts only live reviews; fixed snapshot reviews remain presentation outside the form. `SingleForm` and `RotatingForm` accept `FormReview`, whose `FormReviewPresentation` offers canonical JSON (default) or static attrs. `PaginatedForm` accepts only `PaginatedFormReview` and appends it as the generated final `Review` step; its `PaginatedFormReviewPresentation` offers JSON (default), static attrs, and editable correction rows grouped by field set. When the review supplies `submitLabel`, it owns the submit control and the form suppresses the duplicate shell action. A live review may set `showsSubmissionStatus` to host the feedback after its answer content and before a review-hosted Submit action; at most one live review per form may opt in, and fixed reviews never host feedback. Otherwise the feedback appears near the shell-provided Submit action. Row builders, value formatters, grouping callbacks, empty markers, field-set editing flags, and field display-formatting hooks are not part of the review model. See `docs/adr/0011-review-presentations.md`.

Later edits do not mutate the emitted map. Collection values contributed by components should be immutable or defensively copied when the component type allows mutation.

The form contains no validation rules. It does not block submission because a value looks missing, malformed, or incomplete; validity is the verdict returned by the consuming application.

The form does not automatically close or navigate after success. The application decides what happens next.

## 5. Single form

A single form presents all field components together in one unpaginated body.

It provides:

- deterministic field order;
- focus traversal through the visible fields and actions;
- one Submit action by default.

A single form has no page model and no built-in validation gate. Its continuity means one shared mounted editing session, focus traversal, ownership boundary, and submission context rather than simultaneous visibility of every child. When the ordinary inline body fits, the existing arrangement is unchanged. When it becomes an overflowing body, the form automatically provides a scrollable body region with a persistent vertical scrollbar, focus-following scroll, mouse-wheel scrolling, navigation-mode PageUp/PageDown/Home/End scrolling, and a bottom pinned submit region for the shell-provided Submit action. There is no consuming-application opt-out.

## 6. Paginated form

A paginated form presents a fixed sequence of pages. Each page has a visible title and a deterministic set of field components.

Pagination behavior:

- only one page is active at a time;
- Next moves forward one page;
- Back moves backward one page and is unavailable on the first page;
- Submit is available on the final page;
- page changes do not validate, clear, emit, or transform values;
- page order does not depend on answers;
- inactive page values remain part of the form's aggregate state.

All pages remain mounted so component state survives page changes. Inactive pages must not be visible, focusable, or keyboard-reachable. They may be zero-sized and clipped as in the architecture prototype, provided their component state is retained.

A submission from the final page includes values from all pages, including pages the user never visited. Components supply their initial or default values in that case.

Paginated field set bodies use the same automatic overflowing-body arrangement as single and rotating forms. A fitting body keeps its ordinary bounded-column layout, including direct flex behavior. An overflowing active body is clipped in a scrollable body region with a persistent vertical scrollbar, focus-following scroll, mouse-wheel scrolling, and navigation-mode PageUp/PageDown/Home/End scrolling. Back, Next, and shell-provided Submit remain in the shell's existing pagination action region rather than moving into a separate pinned submit region. A field set with `ownsSubmitAction` keeps its custom action inside the scrollable body. Vertical scroll starts at the top whenever another field set becomes active, before focus-following scroll reveals the active participant, while field state remains retained. As in the other form types, vertical flex children are outside the scrollable-body contract when the body overflows.

## 7. Rotating form

A rotating form presents a fixed sequence of named field sets. Each field set is an independent single-form-like body with its own field components; exactly one field set is active at a time.

Rotation behavior:

- field sets are fixed after mount and their names are required, nonblank after trimming, unique case-sensitively on the trimmed name, and used in trimmed form;
- every field set contains at least one direct field component, and duplicate labels are illegal within one field set but allowed across field sets because only the active form is aggregated;
- a horizontal name strip provides direct named selection through one independently focusable name action per field set; Enter, Space, or a click commits that field set, and activating the already-active field set is a no-op;
- the strip scrolls horizontally when names overflow the available width, and mouse clicks on names and Submit are additive to the keyboard paths;
- with exactly one field set the sole name action remains focusable and clickable, but activation is a no-op because there is no rotation target.

Switching is destructive. A committed switch unmounts the outgoing form, discards its field state, and mounts the incoming form fresh; returning to a field set restores its initial/default values. Rotating to the already-active field set never resets state and emits no change event. After a switch, focus starts on the new form's first field, matching initial mount.

Each field set may override the rotating-level defaults for `submitLabel`, `structureTheme`, `width`, and `theme`. A structural or width override rearranges or resizes the entire navigation shell on switching, not merely the body. Name actions are registered in selector order before the active body, so Tab traversal visits each visible name action, then the fields, then Submit in every structural arrangement.

A field set's optional `TuiThemeData` wraps only that field set's active body — fields, presentation children, and Submit. The navigation shell always resolves colors from the outer ambient theme. As recorded in ADR-0002, per-field-set ambient color overrides apply to active bodies in both paginated and rotating forms; `SingleForm` remains color-blind.

Rotating field set bodies use the same automatic overflowing-body arrangement as single forms. A committed switch mounts the incoming field set at the top of its scrollable body region. A field set with `ownsSubmitAction` keeps that custom action inside scrollable content; the pinned-submit guarantee applies only to shell-provided Submit actions.

Submit emits a rotating-form submission identifying the source field set through `formName` and `formIndex` alongside the active form's label-keyed values, fixed at activation. `onFormChanged` is notification-only and fires only after an actual committed transition, never for the initial form. There is no public rotating controller and no imperative rotation API; consuming applications choose only `initialIndex`.

## 8. Keyboard and focus

Tab and Shift+Tab move through the currently visible focusable fields and actions in display order. In a paginated form, fields on inactive pages are skipped.

When a form or page becomes active, focus starts on its first field. If a page has no fields, focus falls back to its first action.

Enter or Space activates a focused action. Field components own their local editing keys. In multiline text, plain Enter inserts a newline rather than submitting or changing pages.

Paginated Next/Back, rotating field-set names, and Submit are explicit focusable actions. V1 does not reserve global keyboard shortcuts for pagination or submission.

## 9. Component catalog

This catalog is historical. ADR-0004 superseded it with the structurally honest 19-type catalog, and ADR-0005 then folded text suggestions into `TextInput` and `MultilineTextInput`, reducing the current catalog to 18 public field types.

Every catalog component follows the same standalone state-owning contract. V1 may implement the catalog incrementally, but the target families are:

- text-like inputs: single-line text, multiline text, search, email, URL, telephone, password, and text with suggestions;
- numeric inputs: numeric text, steppers, and ranges;
- date/time inputs: date, month, week, time, and local date-time;
- file inputs: typed paths and keyboard path pickers, in single or multiple selection modes;
- color inputs: color text and keyboard palettes;
- choice inputs: radio lists, compact single-selects, checkbox groups, and compact multi-selects;
- boolean inputs: checkboxes, switches, and nullable yes/no fields.

The map contains the component's current answer state, not a validation verdict. Text-centric components preserve the exact current text, including unfinished or malformed input, so the application can validate it. Controls whose interaction is intrinsically typed, such as choices, checkboxes, steppers, and ranges, emit their natural typed values.

A custom field component can participate by following the same contract: it is a class, owns its state, has a unique label, exposes its current value, and does not require the form to own that value.

## 10. Acceptance evidence

The architecture is accepted when tests and a runnable example demonstrate that:

- a field component works without any form;
- a single form emits one label-keyed map;
- sibling component values appear together in that map;
- labels are unique or the configuration fails clearly;
- the emitted map is fixed at submit activation;
- a paginated form retains field state when moving backward and forward;
- inactive pages cannot receive focus;
- a final-page submission includes values from every page;
- a rotating form resets the outgoing field set's state on a committed switch;
- duplicate labels across rotating field sets do not conflict;
- the rotating name strip navigates by keyboard and mouse;
- the form contains no validation rules and passes the same fixed submission to `validate` and `onSuccess`;
- paginated forms validate only on final Submit, and rotating forms lock rotation while the pipeline is busy.
