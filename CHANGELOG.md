## Unreleased

- Fix `PaginatedForm` page bodies so flex children such as `Spacer` and `Expanded` lay out like they do in `SingleForm`: page bodies now use a bounded column with no internal scrolling instead of a scroll view that gave children unbounded height. Page state is still retained across navigation.
- Add `RotatingForm`: a named-entry form shell that mounts one independent single-form-like body at a time, resets outgoing state on every committed switch, and provides a keyboard- and mouse-navigable name strip with Previous/Next actions. Entries may override the submit label, structural theme, width state, and ambient color theme for their active body only.
- Add 44 certified ambient color themes as immutable color-only constants in `package:vesper/themes.dart`, with machine-readable provenance audit data and generated documentation.
- Add ten themed `SingleForm` examples covering five dark and five light certified ambient color themes, each with at most five field components.

## 1.0.0

- Initial version.
