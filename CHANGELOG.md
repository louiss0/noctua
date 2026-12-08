## Unreleased

- Add `SingleForm` structural themes, width states, and optional titles matching the rotating-form structure family: `minimal`, `cardShell`, `modalFrame`, and `inverseBands`.
- Use fixed F1 activation for generated form help in all form types, with a persistent in-form help affordance; `?` remains an additional fixed shortcut in navigation mode, and the configurable help chord API has been removed.
- Change the default `FormLayout` density to moderate spacing (`vertical: 1`, `spacing: 1`).
- Example forms now keep submitted values visible in an in-terminal result screen with an explicit Exit action instead of calling `shutdownApp()` immediately. This avoids the blank-screen behavior caused by nocterm's stdio backend exiting the process before post-`runApp` output code can run.
- Examples no longer write directly to stderr while the TUI is active, and they select explicit ambient color themes instead of triggering Nocterm's OSC terminal-brightness query. This removes the renderer corruption seen when rotating forms switch entries and prevents OSC 11 reply fragments from appearing in text fields.
- Fix `PaginatedForm` page bodies so flex children such as `Spacer` and `Expanded` lay out like they do in `SingleForm`: page bodies now use a bounded column with no internal scrolling instead of a scroll view that gave children unbounded height. Page state is still retained across navigation.
- Add `RotatingForm`: a named-entry form shell that mounts one independent single-form-like body at a time, resets outgoing state on every committed switch, and provides a keyboard- and mouse-navigable name strip with Previous/Next actions. Entries may override the submit label, structural theme, width state, and ambient color theme for their active body only.
- Add 44 certified ambient color themes as immutable color-only constants in `package:vesper/themes.dart`, with machine-readable provenance audit data and generated documentation.
- Add ten themed `SingleForm` examples covering five dark and five light certified ambient color themes, each with at most five field components.

## 1.0.0

- Initial version.
