# ASCII theme separation and inherited-scope composition

Status: accepted

## Context

Noctua's field components and form shells historically embedded Unicode box-drawing characters and markers in their rendering. Applications needing strict printable-ASCII output could not obtain it through the existing ambient color themes, because color themes own palettes only, or through structural themes, because structural themes own arrangement only.

The ASCII concept catalog also showed that one global theme treatment cannot honestly fit every component. Some concepts are universal glyph skins, some fit only particular component anatomies, and some belong to surrounding workflow, navigation, progress, review, validation, submission, or branding chrome. Treating all of those concepts as structural themes would multiply arrangement enums and conflate independent decisions.

Nocterm provides useful layout, input, color, and divider primitives, but its visible box-border styles resolve to fixed Unicode glyph sets. Noctua needs ASCII-specific frame and junction rendering without forking or patching Nocterm.

## Decision

### Keep five theme axes separate

1. An **ASCII skin** is immutable printable-ASCII glyph and control-border data. It may style frames, dividers, focus and selection markers, range and progress glyphs, masks, tree markers, swatch markers, validation markers, and action delimiters.
2. An **ASCII component treatment** is a selective visual adaptation of a strong-fit component anatomy, such as a gauge-like numeric control or bracketed civil date/time segments.
3. An **ASCII shell treatment** is a selective visual adaptation of workflow, navigation, progress, review, validation, submission, or existing-header branding chrome.
4. A **structural theme** remains arrangement-only. It continues to choose shell layout and placement rather than glyph identity or color.
5. An **ambient color theme** remains the sole color source. ASCII configuration carries no `Color`, palette, or `TuiThemeData`.

An `AsciiThemeProfile` composes one ordinary skin, zero or more component treatments, and zero or one shell treatment. The profile does not become a color theme, structural theme, layout system, validation system, or behavior controller.

### Use inherited-scope-only composition

`AsciiThemeScope` is the public composition seam for applications, forms, field-set bodies, and smaller subtrees. The nearest scope wins for descendants. No field-set-specific ASCII override API is added because ordinary inherited-scope nesting already expresses local overrides.

When no scope exists, rendering remains the pre-existing Unicode compatibility mode. Strict ASCII is therefore explicit opt-in behavior rather than a migration requirement.

### Make ASCII data immutable, colorless, and validated

`AsciiSkin`, `AsciiFrameGlyphs`, and `AsciiThemeProfile` are immutable value-like configuration. Glyph tokens are validated at construction time as printable ASCII with role-specific single-cell or non-empty rules. Component treatments are closed catalog values with explicit visual-anatomy ownership; profiles reject duplicates and overlapping ownership instead of relying on ordering.

Named presets are convenience compositions of those pieces, not independent layout implementations and not a mutable runtime registry.

### Guarantee visual-only behavior

ASCII theming must not change answer types, answer values, field registration, state ownership, focus order, Tab traversal, key ownership, validation contracts, submission-map keys or ordering, callback order, navigation ownership, structural target semantics, paginated state retention, or rotating destructive switching.

User-supplied labels, options, descriptions, paths, input text, values, validation messages, workflow messages, explicit masks, and host-builder output are never rewritten to ASCII. Strict ASCII applies only to Noctua-owned chrome and default library punctuation.

### Prefer honest neutral fallback

Unsupported treatment/component/form combinations use neutral ASCII chrome from the profile's ordinary skin rather than forcing a misleading metaphor. Classic Plus is the default neutral fallback skin; an explicitly composed ordinary skin replaces it for neutral chrome. Fallback must remain operable and must not alter interaction semantics.

### Do not fork Nocterm

Nocterm remains an unmodified dependency. Noctua implements its own internal ASCII frame/rule composition for corners, junctions, nonstandard border arrangements, and glyph configurability while continuing to use Nocterm layout, focus, text, input, and ambient color primitives. No upstream patch, vendored copy, or fork is part of the feature.

## Consequences

- Consumers can choose glyphs, selective component metaphors, shell metaphors, structural arrangement, and colors independently.
- Existing applications retain Unicode compatibility rendering unless they explicitly install an `AsciiThemeScope`.
- Treatment support is intentionally selective; documentation and tests must present fallback as a feature rather than a failure.
- Closed treatment catalogs and immutable data keep rendering predictable but mean new component or shell metaphors require explicit library changes.
- Noctua owns additional frame/rule rendering complexity, but avoids the maintenance and compatibility cost of forking Nocterm.
- Host-supplied labels, masks, punctuation, and messages are not overridden by strict-ASCII defaults. Review presentation is configured through closed presentation enums rather than host builders; JSON review presentation uses neutral ASCII fallback, and Review Spine preserves attrs grammar.
