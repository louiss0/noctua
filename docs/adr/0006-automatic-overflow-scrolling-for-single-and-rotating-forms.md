# Automatic overflow scrolling for form bodies

Status: accepted

## Context

`SingleForm`, `PaginatedForm`, and `RotatingForm` previously treated oversized bodies as the consuming host layout's responsibility. Their bodies were bounded columns without internal scrolling, which made direct vertical flex children meaningful but allowed large forms to clip in small terminals. `SingleForm` documentation also described continuity in terms of all children remaining visible together.

Terminal applications need large forms to remain operable when the available screen height is smaller than the body. Scrolling alone is insufficient for keyboard-centric forms because focus can move into clipped content, and a Submit action placed at the end of scrollable content can disappear exactly when the user needs it.

## Decision

Automatic overflow scrolling applies to `SingleForm` and `RotatingForm` only. `PaginatedForm` is unchanged. **This paginated exclusion is superseded by the revision below.** There is no consuming-application opt-out: when the ordinary inline body fits, the existing layout is used; when it overflows, the form structure provides a scrollable body region.

Overflow is measured from the ordinary inline content first. Only overflow activates structural changes, avoiding a circular measurement in which reserving pinned action space would itself cause overflow. Structural themes with inherent bottom action bands keep those bands stable even when content fits.

During overflow:

- the body is clipped by a scrollable body region with a persistent one-cell vertical scrollbar;
- the initial viewport starts at the top;
- the shell-provided Submit action moves into a bottom pinned submit region with theme-native visual treatment;
- horizontal shell centering is unaffected;
- existing vertical body alignment applies only when the content fits, while overflowing content starts top-aligned.

Focus-following scroll performs the minimal adjustment needed to reveal the focused field or action. Terminal resizing and dynamic content-height changes also prioritize keeping the focused participant visible. Mouse-wheel scrolling is available at any time. In navigation mode, arrow keys continue moving focus, PageUp/PageDown scroll the body by pages, and Home/End jump to the body boundaries.

A rotating form resets vertical scroll to the top whenever it mounts another field set, matching that field set's freshly created editing state.

The pinned-submit guarantee applies only to the shell-provided Submit action. A rotating field set with `ownsSubmitAction` keeps its custom submit action inside scrollable content and does not receive the same guarantee. Extremely short terminals are a minimum-height exception: when chrome, one body row, and the pinned submit region cannot coexist, the body row wins.

Vertical flex children are not part of the scrollable-body contract. The implementation may make a best effort to preserve direct `Spacer`/`Expanded` behavior, but no compatibility guarantee is made; unsupported vertical flex should fail clearly rather than render a broken layout.

`SingleForm` continuity is redefined accordingly: continuity means one shared mounted editing session, focus traversal, ownership boundary, and submission context. It no longer means simultaneous visibility of every child.

## Revision: paginated field-set overflow scrolling

This revision supersedes the original `PaginatedForm` exclusion. Automatic overflow scrolling now applies to the active field-set body in `PaginatedForm` as well as to `SingleForm` and `RotatingForm` bodies.

Paginated forms retain their domain invariants: every field set stays mounted, inactive field sets remain zero-sized, invisible, unfocusable, and state-retaining, and aggregate submission semantics are unchanged. Inactive retained bodies do not participate in scroll coordination. A field-set change starts vertical scroll at the top of the newly active body before focus-following scroll reveals the active participant, even though field state survives.

Paginated forms do not need the conditional pinned-submit relocation used by single and rotating forms. Back, Next, and shell-provided Submit already occupy the shell's pagination action region outside the body, so they remain visible while the active body scrolls. A field set with `ownsSubmitAction` keeps its custom submit action inside the scrollable body.

The fitting-body and vertical-flex rules are the same as in the other forms: fitting bodies retain their ordinary bounded-column layout and direct flex behavior, while vertical flex is outside the scrollable-body contract when overflow occurs.

## Considered options

- **Keep overflow as the host layout's responsibility**: rejected because every consumer of a large form would need to solve focus visibility, keyboard scrolling, and Submit visibility independently.
- **Leave Submit inside scrollable content**: rejected because the primary completion action can scroll out of view.
- **Always reserve a pinned action region**: rejected because forms that fit would change arrangement even though no overflow exists.
- **Apply the behavior to paginated forms at the same time**: originally deferred because paginated forms have additional shell-wide navigation actions and were outside the motivating scope; the revision above later adopted this option.
- **Provide a host opt-out**: rejected because overflow scrolling is intended as automatic form behavior rather than optional presentation configuration.
- **Guarantee vertical flex compatibility**: rejected because ordinary scroll viewports give content unbounded height, while vertical flex requires bounded height. Best-effort preservation is allowed, but not contractual.

## Consequences

- This is a behavioral and semantic breaking change for large forms: visibility, body layout, and Submit placement can now depend on terminal height.
- Documentation that promises simultaneous visibility in `SingleForm` must be revised.
- Existing comments and contracts that say oversized content is always the host layout's responsibility no longer apply to single, paginated, or rotating forms.
- Implementation requires more than wrapping the current body in Nocterm's stock vertical scroll viewport: conditional pinning, focus geometry, direct-flex best effort, clear rejection of unsupported flex, and coordination that ignores inactive retained paginated bodies all need deliberate design.
- Rotating forms do not preserve scroll position across field-set switches because the incoming body is a fresh editing session.
- Paginated forms start vertical scroll at the top after a field-set change while retaining the field state mounted in every field set.
