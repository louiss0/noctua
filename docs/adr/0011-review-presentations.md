# Review presentations: JSON, attrs, and editable paginated review

Status: accepted

## Context

`FormReview` used one row-oriented `label: value` presentation for every
answer type and every container. Its public seams were row builders, group
builders, value formatters, grouping callbacks, and empty markers. Those
seams mixed display formatting, sensitive masking, field-set correction,
grouping, and submission feedback into one surface, and they could not
honestly represent a canonical submission-shaped document.

Applications need two different things from a review:

- an exact, deterministic preview of the submission payload, including
  nested collections, nulls, empty strings, typed values, and fixed
  receipts; and
- in paginated forms, an interactive correction surface that groups answers
  by field set and lets the user jump back to the exact field or field set
  that needs correction.

## Decision

### Closed presentation enums and separate public types

Ordinary reviews use a closed `FormReviewPresentation` enum with exactly
`json` (the default) and `attrs`. Paginated reviews use a separate public
`PaginatedFormReview` component and a separate closed
`PaginatedFormReviewPresentation` enum with `json` (the default), `attrs`,
and `editable`. `PaginatedFormReview` is not a subtype of `FormReview` and
has no fixed-review factory. `PaginatedForm.review` accepts only
`PaginatedFormReview`; single forms, rotating forms, fixed receipts, and
standalone reviews use only `FormReview`.

Presentation is application configuration. There is no end-user runtime
presentation toggle. Changing presentation never changes the submission
map, field-state ownership, validation verdicts, success handling, busy
state, cancellation, retry, paginated retention, or rotating destructive
switching.

### JSON review presentation

JSON renders one valid, indented multiline object in submission-map order,
using two-space indentation. It preserves exact `null`, `""`, `[]`, `{}`,
`false`, and `0` meanings. Sensitive nonempty answers render as the
configured or skin-supplied mask string; this masking rule takes precedence
over exact `false` and `0` display because those answers are still nonempty
secrets when marked sensitive. Empty sensitive answers keep their exact empty
JSON representation. Strings, numbers, and booleans encode
naturally. Lists, sets, and other iterables encode recursively as arrays in
iteration order. String-keyed maps encode recursively as objects in
iteration order. Date and time values use ISO-8601 text, colors use
canonical lowercase hex (including alpha when present), file paths use their
exact path text, and unsupported custom objects use deterministic string
conversion.

Non-finite numbers, circular structures, maps with non-string keys, and
other values without a faithful representation throw an encoding error
rather than silently flattening. JSON presentation adds no focusable
document participants and no JSON-specific editing-mode keyboard scrolling;
the existing form overflow scrolling model applies.

### Attrs review presentation

Attrs renders static, human-readable key-and-value rows. Wide rows use a
padded rendered key, an equals sign, a space, and the value; compact rows
use `key=value` without padding. Rendered key width is computed across the
whole review, including all field-set groups in editable presentation.
Compact layout activates when the aligned key column would consume more
than half of the available body width, or when wide `key = value` syntax
would leave no terminal cell for the value.

Keys and values are quoted using slog-inspired rules when they contain
Unicode whitespace, non-printing characters, double quotes, or equals
signs; empty strings are quoted as `""`. Null renders as `null`; booleans
and finite numbers render plainly; strings render plainly unless quoting is
required. Date/time, color, file-path, and unsupported custom objects use
the same canonical scalar text as JSON before quoting. Lists use a
Go-inspired bracketed space-separated shape; maps use a compact
`map[key:value ...]` shape with entries sorted by rendered key. The
composed collection text is quoted as one value when whitespace requires it.
Widths are measured in terminal cells rather than UTF-16 code units, so wide
Unicode answers align and wrap honestly. Rows wrap within one logical row:
wide continuations align under the shared value column, and compact
continuations align under that row's own value start.

Attrs presentation is purely static and never registers focusable rows or
activation behavior. The same grammar, masking, alignment, wrapping, and
compact fallback apply in live, fixed, single, rotating, paginated, and
standalone reviews.

### Editable paginated review

`PaginatedFormReviewPresentation.editable` is valid only for the live
paginated review. It renders the same attrs value grammar grouped under
field-set headings. Every row is a focus participant in visual/mounting
order; activating a row uses the controller's field-reveal behavior to focus
the exact source field, activating its field set first when needed. Each
group's Edit action appears after that group's rows and uses the
controller's field-set navigation behavior. The action label comes from the
paginated review's `editLabel` option (default `Edit`).

Up and Down are handled only while a row is focused, move by logical row
(not wrapped visual line), wrap across all rows in all groups, and skip
non-row participants such as Edit, feedback, and submit actions, which
remain reachable through ordinary Tab traversal. No new editing-mode
behavior is added for PageUp, PageDown, Home, or End. Focused rows use the
existing non-primary action focus treatment: bold primary foreground.
Row movement and visibility reuse the existing paginated overflowing-body
scroll region and focus-following scroll; no nested viewport is introduced.

### Remove row-oriented and display-formatting seams

The row-oriented customization model is removed outright: `FormReviewRow`,
the formatter/row/grouping typedefs, `valueFormatter`, `rowBuilder`,
`groupRows`, `groupBuilder`, `emptyMarker`, and `fieldSetEditing` are gone.
The field-level display-formatting chain is also removed: field state
`formatValue`, controller registration plumbing for it, field-view
`formatValue`, and catalog field overrides no longer exist. Sensitive
metadata, explicit masks, headings, context labels, review-hosted
submission status, and review-hosted submit configuration remain because
they are meaningful across all presentations.

### ASCII Review Spine

Review Spine treats JSON as an unsupported combination and uses neutral
ASCII fallback. For attrs and editable presentation it may frame, group,
align, and add its decorative signature chrome, but it preserves attrs
key-and-value tokens rather than substituting ledger `key | value` rows.
Strict ASCII continues to apply only to Noctua-owned chrome and default
punctuation; user-supplied labels and answer text are not rewritten.

## Consequences

- Consumers get a canonical, deterministic submission preview by default
  and an explicit static attrs option without display-formatting hooks.
- Paginated forms gain an interactive correction surface whose editable
  choice is visible in a paginated-only type and enum; ordinary reviews
  cannot be configured with editable presentation.
- Values that cannot be represented faithfully fail loudly instead of
  producing misleading flattened output.
- This is a breaking change within the unreleased `2.0.0` major-version
  line. Migration is mechanical: replace paginated `FormReview` with
  `PaginatedFormReview`, choose a presentation enum value, and remove
  obsolete formatting, row, grouping, and empty-marker configuration.
