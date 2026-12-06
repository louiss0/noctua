## Unreleased

- Add `RotatingForm`: a named-entry form shell that mounts one independent single-form-like body at a time, resets outgoing state on every committed switch, and provides a keyboard- and mouse-navigable name strip with Previous/Next actions. Entries may override the submit label, structural theme, width state, and ambient color theme for their active body only.
- Add a `rotating` mode to the questionnaire example presenting the same fields as independent named entries.
- Add 44 certified ambient color themes as immutable color-only constants in `package:vesper/themes.dart`, with machine-readable provenance audit data and generated documentation.
- Add ten themed `SingleForm` examples covering five dark and five light certified ambient color themes, each with at most five field components.

## 1.0.0

- Initial version.
