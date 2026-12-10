## Unreleased

- Rename the package from `vesper` to `noctua`: imports become `package:noctua/noctua.dart` and `package:noctua/themes.dart`.
- Add `FormSubmitScope` and `FormSubmitAction` so body content — such as a review screen — can host the form's real submit button. `FieldSet.ownsSubmitAction` suppresses the shell's own submit while that set is active; `FormReview.fieldSetEditing` groups live answers by field set with per-set Edit actions that jump back to that set, and `FormReview.submitLabel` renders a `FormSubmitAction` inside the review body.
- Reorganize examples by form type: one runnable file per practical form — five `SingleForm`, four `PaginatedForm`, and three `RotatingForm` examples.
- Unify `FormPage` and `RotatingFormEntry` into `FieldSet`, a single named body type accepted by both `PaginatedForm` and `RotatingForm` via their new `fieldSets` parameter. Field set names must be unique and nonblank. All per-set overrides (`theme`, `submitLabel`, `structureTheme`, `width`, `layout`) now apply in both containers, so paginated field sets can carry their own ambient color theme and structural theme. `FormPage`, `RotatingFormEntry`, the `pages`/`entries` parameters, `FormPageScope`, `setActivePage`, `setActiveEntry`, `activePageIndex`, `activeEntryIndex`, `activeEntryName`, `pageIndex`, `pageTitles`, and `entryNames` are renamed or deprecated in favor of field-set vocabulary (`FieldSetScope`, `setActiveFieldSet`, `activeFieldSetIndex`, `activeFieldSetName`, `fieldSetIndex`, `fieldSetNames`). See `docs/adr/0002-unified-field-sets.md`.
- Add `SingleForm` structural themes, width states, and optional titles matching the rotating-form structure family: `minimal`, `cardShell`, `modalFrame`, and `inverseBands`.
- Use fixed F1 activation for generated form help in all form types, with a persistent in-form help affordance; `?` remains an additional fixed shortcut in navigation mode, and the configurable help chord API has been removed.
- Change the default `FormLayout` density to moderate spacing (`vertical: 1`, `spacing: 1`).
- Example forms now keep submitted values visible in an in-terminal result screen with an explicit Exit action instead of calling `shutdownApp()` immediately. This avoids the blank-screen behavior caused by nocterm's stdio backend exiting the process before post-`runApp` output code can run.
- Examples no longer write directly to stderr while the TUI is active, and they select explicit ambient color themes instead of triggering Nocterm's OSC terminal-brightness query. This removes the renderer corruption seen when rotating forms switch field sets and prevents OSC 11 reply fragments from appearing in text fields.
- Fix `PaginatedForm` page bodies so flex children such as `Spacer` and `Expanded` lay out like they do in `SingleForm`: page bodies now use a bounded column with no internal scrolling instead of a scroll view that gave children unbounded height. Page state is still retained across navigation.
- Add `RotatingForm`: a form shell for named field sets that mounts one independent single-form-like body at a time, resets outgoing state on every committed switch, and provides a keyboard- and mouse-navigable name strip whose field-set names are the only rotation actions. Field sets may override the submit label, structural theme, width state, and ambient color theme for their active body only.
- Add 44 certified ambient color themes as immutable color-only constants in `package:noctua/themes.dart`, with machine-readable provenance audit data and generated documentation.
- Add ten themed `SingleForm` examples covering five dark and five light certified ambient color themes, each with at most five field components.

## 1.0.0

- Initial version.
