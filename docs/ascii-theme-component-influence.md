# ASCII theme component influence

This page records how the ASCII theme concepts can influence Noctua's field components. It is a design reference, not committed production API documentation. For the user-facing production model and concrete support matrix, see [`ascii-themes.md`](ascii-themes.md).

The central rule is that **a theme is not required to influence every component**. Some themes are universal ASCII skins, some are workflow or form-shell arrangements, and some should affect only one component family. Treating every theme as globally applicable makes the catalog look more redundant than it really is.

## Current constraint

Strict ASCII rendering is not yet a production capability. Nocterm has side-specific `BoxBorder` edges and ASCII `-`/`|` dividers, but it has no ASCII `BoxBorderStyle` or configurable border glyph set. Noctua's field components also hard-code several Unicode markers. The influence levels below therefore describe design intent and implementation priority, not current behavior.

## Influence levels

| Mark | Level | Meaning |
|---|---|---|
| `C` | Component-shaping | The theme changes the component's presentation anatomy or arrangement, not just its glyphs. |
| `S` | ASCII skin | The component keeps its current structure but can adopt themed borders, markers, dividers, fill glyphs, masks, or selection indicators. |
| `-` | Weak | The theme has little useful effect on this family. Use neutral fallback chrome rather than forcing the motif. |

A theme can also primarily affect the surrounding form shell: pagination progress, rotating navigation, validation panels, review, and submission chrome. Those are not field components, so the matrix names them in the “best surface” column instead of pretending that every field must participate.

## What can be influenced in each component

This inventory includes existing chrome and plausible presentation additions. It describes what a theme may own visually; it does not imply that every listed surface already exists.

| Components | Potentially influenceable presentation anatomy |
|---|---|
| `TextInput`, `EmailInput`, `UrlInput`, `TelephoneInput` | input frame corners and edges, focused frame treatment, placeholder treatment, cursor/selection color through the ambient color theme |
| `MultilineTextInput` | the same input-frame anatomy, plus internal row separation or continuation treatment |
| `SearchInput` | text-input anatomy plus a clear/empty-state affordance |
| `PasswordInput` | text-input anatomy plus the mask glyph |
| `SuggestedTextInput` | text-input anatomy plus the attached or detached suggestion list, highlight marker, and drawer border |
| `NumericTextField` | input frame, numeric alignment, unit or precision annotation |
| `IntegerStepperField`, `DecimalStepperField` | decrement/increment brackets, value cell, min/max or step annotation |
| `IntegerRangeField`, `DecimalRangeField` | track brackets, fill glyph, empty glyph, knob glyph, scale ticks, value readout |
| `DateField`, `MonthField`, `WeekField`, `TimeField`, `LocalDateTimeField` | segment delimiters, separators, active-segment emphasis, fixed-width segment cells |
| `FilePathInput`, `MultiFilePathInput` | path input frame, path separators, add/remove affordance, path list treatment |
| `FilePickerInput`, `MultiFilePickerInput` | breadcrumb treatment, tree branch glyphs, directory/file distinction, selection markers, picker panel frame |
| `ColorTextInput` | text input frame, swatch preview frame, color-channel readout |
| `ColorPaletteInput` | swatch cell frame, selected-swatch marker, swatch labels, palette grid dividers |
| `RadioList` | selected/unselected radio glyphs, horizontal or vertical arrangement, option descriptions, highlight marker |
| `CompactSingleSelect` | closed-value frame, open/closed indicator, option-list border, highlight marker |
| `CheckboxGroup` | checked/unchecked glyphs, row/column arrangement, matrix rules where applicable |
| `CompactMultiSelect` | closed-summary frame, selected-value chips, temporary selection rows, open/closed indicator |
| `CheckboxField` | checkbox glyph and concise state label |
| `SwitchField` | track/thumb or textual on/off control anatomy |
| `YesNoField` | yes/no glyphs, selected state, highlighted state, empty nullable state |

Ambient color remains independent. None of these influence points requires a theme to own colors.

## Preferred-theme influence matrix

The preferred groups are foundational ASCII frames, workflow/navigation/progress themes, and component-forward themes.

| Theme | Text | Num | Date | File | Color | Choice | Bool | Best surface |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| 1 Classic Plus | S | S | S | S | S | S | S | universal baseline field chrome |
| 2 Twin Rail | S | S | S | S | S | S | S | modal/card shell plus field chrome |
| 3 Soft Slash | S | S | S | S | S | S | S | friendly universal field chrome |
| 4 Dot Matrix | S | S | S | S | S | S | S | quiet low-density field chrome |
| 5 Hash Wall | S | S | S | S | S | S | S | heavy focus and warning chrome |
| 6 Star Console | S | S | S | S | S | S | S | compact choice/boolean-heavy forms |
| 7 Bracket Engine | S | S | S | S | S | S | S | compact/action-heavy field chrome |
| 8 Pipe Ledger | S | S | S | S | S | S | S | tabular field and review chrome |
| 9 Caret Gate | S | S | S | S | S | S | S | wizard actions and focused controls |
| 10 Underscore Typeform | S | S | S | S | S | S | S | minimalist text/date input chrome |
| 31 Step Rail | - | - | - | - | - | - | - | paginated-form progress rail |
| 32 Breadcrumb Wizard | - | - | - | - | - | - | - | paginated-form navigation shell |
| 33 Milestone Line | - | - | - | - | - | - | - | compact stepper header |
| 34 Mission Control | - | - | - | - | - | - | - | operational progress shell |
| 35 Cockpit Checklist | - | - | - | - | - | S | C | boolean checklist and final review |
| 36 Kanban Console | - | - | - | - | - | - | - | rotating/paginated workflow shell only |
| 37 Calendar Strip | - | - | C | - | - | - | - | date/month/week presentation |
| 38 Packet Tracker | - | - | - | S | - | - | - | file/deployment workflow shell |
| 39 Pipeline Runner | - | - | - | - | - | - | - | staged submission/validation shell |
| 40 Review Spine | - | - | - | - | - | - | - | review-first form and submission chrome |
| 41 Gauge Cluster | - | C | - | - | - | - | - | steppers, ranges, and dense numeric readouts |
| 42 Radio Dial | - | - | - | - | - | C | C | horizontal radio and yes/no choices |
| 43 Checkbox Matrix | - | - | - | - | - | C | S | multi-select matrix presentation |
| 44 Segment Ledger | - | - | C | - | - | - | - | segmented civil date/time input |
| 45 Path Explorer | - | - | - | C | - | - | - | file-picker tree presentation |
| 46 Swatchboard | - | - | - | - | C | - | - | color palette presentation |
| 47 Vault Door | C | - | - | - | - | - | - | password/credential input |
| 48 Suggestion Dock | C | - | - | - | - | - | - | typeahead suggestion presentation |
| 49 Triage Console | - | - | - | - | - | - | - | validation summary and issue-focus chrome |
| 50 Night Owl | S | S | S | S | S | S | S | branded shell plus quiet baseline field chrome |

A family-level `C` or `S` means the theme has meaningful influence on at least one prominent member of that family. It does not mean every member should receive the same treatment; the exceptions below are authoritative.

## Workflow surfaces outside the field matrix

Most workflow themes should not alter field bodies directly. Their value is in the form shell that coordinates the fields:

| Theme | Shell surface it can influence |
|---|---|
| 31 Step Rail | paginated progress items, done/current/upcoming markers, active field-set side panel |
| 32 Breadcrumb Wizard | completed/current/upcoming crumbs, separators, compact back/next language |
| 33 Milestone Line | stepper nodes, connecting rules, condensed progress readout |
| 34 Mission Control | module headings, countdown-style progress, operational status banners |
| 35 Cockpit Checklist | boolean checklist rows, warning panels, final go/no-go review |
| 36 Kanban Console | rotating/paginated stage columns and card placement |
| 37 Calendar Strip | date-oriented shell header and calendar context around segmented fields |
| 38 Packet Tracker | hop diagrams, acknowledgements, transfer/progress status around file workflows |
| 39 Pipeline Runner | stage sequence, completed/failed stage markers, submission progress |
| 40 Review Spine | grouped answers, edit tabs, signature line, final submit placement |

This separation is intentional: the shell can carry a strong workflow metaphor while each field keeps a legible neutral control.

## Component-specific exceptions

Family-level marks are not permission to apply a motif blindly. These exceptions should guide implementation priority.

| Theme | Strong fit | Partial fit | Weak or inappropriate fit |
|---|---|---|---|
| 35 Cockpit Checklist | `CheckboxField`, `SwitchField`, `YesNoField` | `CheckboxGroup` | text, file, color, and date/time fields |
| 37 Calendar Strip | `DateField`, `MonthField`, `WeekField` | `LocalDateTimeField` | `TimeField`, non-date components |
| 38 Packet Tracker | file-oriented form progress and status | `FilePathInput`, `MultiFilePathInput` | picker trees, most field bodies |
| 41 Gauge Cluster | steppers and range fields | `NumericTextField` | non-numeric components |
| 42 Radio Dial | horizontal `RadioList`, `YesNoField` | `CompactSingleSelect` | checkbox and multi-select controls |
| 43 Checkbox Matrix | `CheckboxGroup`, `CompactMultiSelect` | `CheckboxField` | radio and yes/no controls |
| 44 Segment Ledger | all five segmented date/time fields | numeric steppers with fixed-width cells | free text, choice, file, and color controls |
| 45 Path Explorer | `FilePickerInput`, `MultiFilePickerInput` | typed path inputs | non-file controls |
| 46 Swatchboard | `ColorPaletteInput` | `ColorTextInput` | non-color controls |
| 47 Vault Door | `PasswordInput` | `TextInput` for tokens or secrets | ordinary text input and non-text controls |
| 48 Suggestion Dock | `SuggestedTextInput` | `SearchInput` | controls without suggestions |
| 49 Triage Console | validation summary and focus-action chrome | review/status panels | normal field bodies |
| 50 Night Owl | outer shell/title branding | universal ASCII skin | component-specific restructuring |

## Deprioritized and overlapping themes

Themes 11-30 remain useful as reference material, but they should not be implemented as another batch of near-identical skins. Their reusable ideas should be folded into the preferred themes or reserved for narrow shells.

| Theme | Redundancy or narrow value | Salvageable influence |
|---|---|---|
| 11 DOS Setup | overlaps Twin Rail and Classic Plus | uppercase installer shell, key legend |
| 12 ncurses Dialog | overlaps Classic Plus | centered modal shell and ASCII shadow |
| 13 Mainframe 3270 | overlaps Hash Wall | rigid uppercase columns, command prompt |
| 14 Teletype | overlaps Dot Matrix | perforated edges, end-of-input footer |
| 15 BBS Door | overlaps Star Console | symmetrical menu chrome, yes/no hotkeys |
| 16 Man Page | overlaps Underscore Typeform | document-section headings and hanging indentation |
| 17 Git Diff | narrow but distinct | review diff markers and conflict-style validation |
| 18 Compiler Output | narrow but distinct | diagnostic-shaped validation messages |
| 19 Debugger Watch | narrow but distinct | current-row/watch-style focus treatment |
| 20 tmux Pane | overlaps File Cabinet and rotating navigation | pane status line |
| 21 Punched Card | overlaps Segment Ledger | fixed-width numeric/date cells |
| 22 Ledger Book | overlaps Pipe Ledger | accounting-style review totals |
| 23 Spreadsheet Grid | overlaps Checkbox Matrix | coordinates for matrix input |
| 24 Database Table | overlaps Pipe Ledger | query-result review tables |
| 25 File Cabinet | overlaps rotating navigation shells | folder-tab presentation |
| 26 Shipping Manifest | overlaps Cockpit Checklist and Hash Wall | stamped labels and checklist packaging |
| 27 Boarding Pass | narrow but distinct | perforation and tear-off review stub |
| 28 Field Notebook | overlaps Underscore Typeform | punched margin holes and annotations |
| 29 Blueprint | narrow but distinct | dimension lines and measurement labels |
| 30 Graph Paper | overlaps Spreadsheet Grid | lattice alignment for numeric/date input |

## Implementation consequences

1. Build a shared ASCII glyph/border model before implementing individual themes.
2. Treat foundational themes as the compatibility baseline because they can skin every field family.
3. Treat workflow themes as form-shell features first. Do not force their motifs into unrelated field bodies.
4. Implement component-forward themes only for their strong-fit components. Use a neutral fallback elsewhere.
5. Keep color independent. ASCII themes should control glyphs, border arrangement, dividers, progress anatomy, and control markers, not palettes.
6. Preserve interaction contracts. Theming may alter presentation anatomy, but not focus order, key ownership, answer types, or submission behavior.
7. Do not implement all 50 as separate layout systems. Most should be data-driven combinations of an ASCII skin, a border arrangement, and a small number of component-specific adaptations.
