# Certified and compatibility ambient color themes

Status: accepted

The project will offer 50 selectable ambient color themes without changing the curated structural-theme model: 44 certified ambient color themes defined by this project plus the 6 ambient color themes already built into Nocterm. The certified themes will be exposed as immutable, color-only, top-level `TuiThemeData` constants in a separate public themes library; forms themselves remain color-blind and consuming applications continue to supply the ambient theme through `TuiTheme` or `NoctermApp`.

Certified ambient color themes must satisfy strict quality gates: semantic adaptation and hand review rather than blind palette copying, 4.5:1 contrast for semantic text pairs after ANSI-256 quantization, color-vision-deficiency simulation with a documented CIEDE2000 separation threshold, verified strict-permissive licensing, and meaningful visual distinctness. The six Nocterm themes are compatibility ambient color themes: they count toward the 50 and are documented as selectable, but they remain upstream-controlled and are exempt from the certified quality gates because changing or redefining them would fork their established visual identity.

A metadata-rich runtime catalog, generated structural permutations, mutable theme refinement, and direct form color parameters were rejected. Runtime code stays color-only; provenance lives in non-runtime audit data and documentation. Certified constant names and exact colors are immutable once published, so the final list requires explicit maintainer approval before release.

## Revision: RotatingForm per-entry body themes

`RotatingForm` introduces one narrow exception to the color-blind forms rule. Each `RotatingFormEntry` may carry an optional `TuiThemeData` that wraps only that entry's active body — its fields, direct presentation children, and Submit action. Because entries are mutually exclusive single-form-like bodies and only one is mounted at a time, the override behaves like swapping the ambient theme for an independent sub-application rather than giving a form internal color parameters.

The exception is deliberately bounded:

- it applies only to `RotatingFormEntry.theme`;
- it wraps only the active entry body — the name selector, Previous/Next actions, bands, borders, and all other shell chrome always resolve colors from the outer ambient theme;
- `SingleForm` and `PaginatedForm` remain color-blind and gain no color parameters;
- structural themes (`RotatingFormStructureTheme`) still select arrangement only and carry no palette.

## Revision: field-set body themes (supersedes the paginated restriction)

ADR-0002 unified `FormPage` and `RotatingFormEntry` into a single `FieldSet` type. With that unification, the ambient-theme override moves from `RotatingFormEntry.theme` to `FieldSet.theme` and therefore applies to the active body in **both** paginated and rotating forms. `PaginatedForm` is no longer color-blind at the per-field-set level; `SingleForm` remains color-blind, and each container's surrounding shell — pagination chrome, name strip, bands, borders — still resolves colors from the outer ambient theme. All other bounds of the exception are unchanged.
