# Paginated form color roles

This document records the semantic color-role mapping that the six `PaginatedForm` structural themes follow. The **structural theme** decides where each semantic role is used; the ambient color theme (`TuiTheme`/`TuiThemeData`) decides what colors those roles represent. The two are independent axes: a consuming application can change layout and palette separately.

## Independent axes and the public interface

`PaginatedFormStructureTheme` selects layout only: `cardShell`, `minimal`, `summaryAside`, `stepperHeader`, `modalFrame`, and `inverseBands`. It carries no color palette or color-theme selection. `PaginatedFormWidth` (compact 60%, wide 80%, full 100%) is likewise independent of color.

`PaginatedForm` exposes no color configuration: there is no color-theme parameter, no palette parameter, no per-structure color override, and no structure-specific theme selection. A consuming application restyles a paginated form only through the ambient theme — a built-in `TuiThemeData` or a custom instance supplied via `NoctermApp(theme:)` or a `TuiTheme` ancestor.

Structural renderers consume `TuiTheme.of(context)` and reference semantic roles only. They contain no literal colors, hex values, or hard-coded palette constants.

## Paired foreground/background rule

Structural regions pair a fill role with the foreground role meant to sit on it, so text stays readable on filled regions:

- **Primary-filled region**: `primary` fill with `onPrimary` foreground.
- **Surface-filled region**: `surface` fill with `onSurface` foreground, or a semantic accent foreground such as `secondary` for quiet emphasis.
- **Ordinary canvas**: `background` with `onBackground`. The form never paints the canvas itself — the application shell owns that pair (`NoctermApp` fills the screen with `background`/`onBackground` before rendering children) — so structures treat unpainted areas as canvas and choose `onBackground`-paired roles there.

## Shared progress semantics

Where a structural theme shows progress metadata — a step list or the `█░ n/m` progress text — the roles are consistent across structures:

- **Active** step or node: `primary`, either as foreground emphasis or as the `primary`/`onPrimary` filled pair, depending on the structure (see the per-structure notes below).
- **Completed** step: `success`.
- **Upcoming or inactive** step: `outline` or another subdued semantic role.

`secondary` is used as subdued accent foreground for structural metadata such as the field-set header and progress text; it is not a progress-state role.

## Pagination actions

Back, Next, and Submit are `FormAction` components. Focused rendering is fixed: a focused primary action uses the `primary`/`onPrimary` pair (foreground `onPrimary` on `primary` fill); a focused non-primary action uses `primary` foreground. Unfocused actions select their foreground role from the surface beneath them through `FormActionSurface`:

- `FormActionSurface.surface` (the default): `onSurface`, for actions inside `surface`-filled regions.
- `FormActionSurface.canvas`: `onBackground`, for actions on the ordinary canvas.

`minimal` and `summaryAside` place their actions on the canvas and pass `FormActionSurface.canvas`; `cardShell`, `modalFrame`, `stepperHeader`, and `inverseBands` place actions on `surface` fills and keep the default.

## Per-structure mapping

### cardShell

Reads as a raised, contained panel.

- Whole form: `surface` fill with a rounded `outline` principal border.
- Field-set header (`Step n/m: title`): `secondary` bold foreground on `surface`.
- Separator above the actions: `outlineVariant` divider.
- Field-set body and actions: on `surface`; actions use the default `FormActionSurface.surface`.
- `primary` appears only in the focused action state.

### minimal

The lowest-color treatment; no structural fill anywhere.

- Field-set header: `secondary` bold foreground on the canvas.
- Two horizontal rules above and below the body: `outline`.
- Field-set body: on the canvas.
- Actions: on the canvas with `FormActionSurface.canvas` (`onBackground` unfocused).

### summaryAside

Field-set content stays on the ordinary canvas; progress metadata moves to a side panel.

- Field-set header: `secondary` bold foreground on the canvas.
- Field-set content: on the canvas.
- Aside: `surface` fill with a rounded `outlineVariant` border (18 or 24 columns depending on form width).
- Inside the aside, on `surface`: the `PROGRESS` label uses `secondary` bold foreground, the `█░ n/m` progress text uses `secondary`, and the step list follows the shared progress semantics — the whole active `'● title'` run uses `primary` foreground (bold), completed steps use `success`, upcoming steps use `outline`.
- Separator and actions: on the canvas; actions use `FormActionSurface.canvas`.
- The active step is deliberately a quiet foreground marker rather than a filled node: the aside is metadata that must not overwhelm the field-set fields.

### stepperHeader

Step position is the dominant visual element.

- Step nodes centered above the body, joined by `outline` connectors: the active node is a filled `primary`/`onPrimary` pair (bold); completed nodes use `success` foreground on a `surface` node fill; upcoming nodes use `outline` foreground on a `surface` node fill. Node borders take the same semantic color as the node state.
- Divider under the node row: `outline`.
- Field-set body: on the canvas.
- Bottom toolbar: full-width `surface` band containing the Back action, a centered `secondary` progress text, and the Next/Submit action; actions use the default `FormActionSurface.surface`.
- This structure renders no separate `Step n/m: title` header line; field-set titles appear inside the node labels.

### modalFrame

Reads as a deliberate dialog or task frame.

- Whole form: `surface` fill with a `primary` double border.
- Frame title (` STEP n/m `, centered on the border): `primary` bold foreground — an accent, not a fill.
- Field-set header: `secondary` bold foreground on `surface`.
- Two internal separators: `outlineVariant` dividers with double style.
- Field-set body and centered actions: on `surface`; actions use the default `FormActionSurface.surface`.

### inverseBands

The strongest inversion: filled bands above and below a canvas body.

- Top band: full-width `primary` fill; the field-set header uses the paired `onPrimary` foreground (with explicit `primary` background) in bold.
- Field-set body: on the canvas.
- Bottom band: full-width `surface` fill containing the Back action, an `outline` progress text, and the Next/Submit action; actions use the default `FormActionSurface.surface`.

## Roles the structural chrome does not use

`error`, `warning`, `onError`, `onSuccess`, `onWarning`, `onSecondary`, and `selectionColor` are available on `TuiThemeData` but unused by paginated-form structural chrome. Field component internals own their own color use — focus, editing, and answer presentations — and are outside this mapping.
