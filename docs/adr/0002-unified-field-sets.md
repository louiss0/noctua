# Unified field sets across paginated and rotating forms

Status: accepted

Paginated and rotating forms previously defined near-identical body types under different names: `FormPage` (title, children, layout) and `RotatingFormEntry` (name, children, layout, theme, submitLabel, structureTheme, width). The two are unified into a single `FieldSet` type accepted by both containers. A field set's identifier is `name` — chosen over `title` because one term must serve both the paginated page header and the rotating name strip.

The container, not the field set, owns the semantics: in a paginated form a field set is a step — state is retained and Next moves forward; in a rotating form it is an independent body — switching is destructive and identity comes from the name strip. Because the type is shared, all per-set overrides now apply uniformly: `theme`, `structureTheme`, `width`, `submitLabel`, and `layout` may differ per field set in a paginated form just as they could per entry in a rotating form.

## Consequences

- Paginated forms inherit the rotating form's name invariant: field set names must be unique and nonblank (after trimming). Previously page titles were unconstrained.
- `RotatingFormSubmission.formName` and `RotatingFormChange.activeName` are unchanged in meaning; they now report the field set name.
- This revises ADR-0001's per-entry theme exception: `PaginatedForm` is no longer color-blind — a field set's ambient color theme applies to its active body in both containers. `SingleForm` remains color-blind, and the surrounding shell of either container still resolves colors from the outer ambient theme.

## Considered options

- Keep `FormPage` and `RotatingFormEntry` as separate types: rejected because it forces consumers to express the same body twice and invites drift between the two override sets.
- Share a type but restrict overrides per container (e.g. theme only in rotating): rejected because it makes the type agnostic in name only and preserves an arbitrary asymmetry.
