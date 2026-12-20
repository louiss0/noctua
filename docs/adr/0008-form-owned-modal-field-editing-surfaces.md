# Form-owned modal field editing surfaces

Status: accepted

## Context

`TransferField` introduces an editing model that can be too large for ordinary inline field presentation: two adaptive scrolling sides, batch marks, locked rows, keyboard movement, and long option lists. A modal editing surface gives that interaction room, but a field is a leaf inside a form layout and cannot honestly paint over the whole terminal by itself.

Nocterm's `Navigator`/`Overlay` cannot be assumed because the common `NoctermApp(child: ...)` composition creates no navigator. Application-owned overlay plumbing would force every consumer to reconstruct the same integration and would separate the surface from the form's focus, generated-help, overflow, and navigation-mode coordination. A field-local overlay would only fill the field's own bounds, so it would be modal in name only.

## Decision

Noctua forms own modal field editing surfaces. A field may request a temporary surface through the shared form-interaction layer; the form hosts it above the underlying form content while that content remains mounted. The surface fills the form's allocated region. It is full-screen only when the consuming application gives the form the full terminal.

The form owns presentation hosting and input coordination. The field owns the editing model presented inside the surface, including draft state, commitment, cancellation, key behavior, and answer ownership. While a surface is active, the field reports modal input capture so form-level navigation chords do not steal keys.

`TransferField.modal` is the first consumer of this seam. Standalone modal use is unsupported initially and must fail with a clear configuration error rather than silently falling back to inline editing.

## Considered options

- **Nocterm Navigator routes**: rejected because navigation is optional in Nocterm applications and absent from the common child-only composition.
- **Application-owned overlays**: rejected because every consumer would duplicate form integration and the surface would no longer be a reusable field behavior.
- **Field-local overlay painting**: rejected because it cannot escape parent layout constraints and therefore cannot provide the promised full-region surface.
- **Inline-only transfer editing**: rejected because long lists and batch-oriented editing benefit materially from a large adaptive surface, even though inline editing remains the default.

## Consequences

- “Full screen” must never be documented as unconditional terminal ownership; the precise contract is the form's allocated region.
- The shared form-interaction layer gains a small hosting seam that future field components may use, but it should not expose a general public controller for arbitrary application overlays.
- Modal surfaces must coexist with generated help, form overflow scrolling, focus restoration, paginated field sets, and rotating form state semantics.
- Modal presentation does not change answer ownership or validation semantics. The field remains the sole owner of its answer; validation and side effects remain application-owned.
