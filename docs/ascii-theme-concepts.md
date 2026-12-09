# ASCII theme concepts

This page records 50 possible strict-ASCII visual themes for Noctua form components. It is a concept catalog and design reference, not committed production API documentation. For the user-facing production model, composition contract, and support matrix, see [`ascii-themes.md`](ascii-themes.md).

## Current direction

The preferred implementation candidates are the three least redundant groups:

- **Foundational ASCII frames** (themes 1-10), because they can act as broad ASCII skins;
- **Workflow, navigation, and progress** themes (31-40), because they primarily improve form shells rather than pretending every field needs the same motif;
- **Component-forward themes** (41-50), because they have clear narrow component fits.

Themes 11-30 remain in the catalog as reference ideas, but they are deprioritized because many overlap the preferred groups. Their salvageable ideas are recorded in `docs/ascii-theme-component-influence.md` rather than treated as another batch of near-identical skins.

A theme is not expected to influence every component correctly. Component compatibility, weak fits, and component-specific exceptions are documented in [`ascii-theme-component-influence.md`](ascii-theme-component-influence.md).

## Design model

These concepts should not become 50 unrelated structural enums. The intended separation is:

1. **Structural theme** - arrangement, such as card, modal, aside, stepper, rail, bands, or ledger.
2. **ASCII skin** - characters used for frames, dividers, controls, progress, sliders, and review chrome. It does not choose colors and does not by itself rearrange form structure.
3. **Ambient color theme** - colors, independent of layout and glyphs.

A data-driven ASCII skin could eventually expose values such as:

```text
frame:      + - | + + +
focused:    # = | # # #
radioOn:    (*)
radioOff:   ( )
checkOn:    [x]
checkOff:   [ ]
slider:     [=====o-----]
progress:   [###---] 2/5
stepDone:   [x]
stepActive: [>]
stepTodo:   [ ]
```

Strict ASCII support cannot be added today merely by adding color constants. Existing components hard-code several Unicode box-drawing characters and marker glyphs, so a production implementation needs an ASCII glyph/border abstraction or an upstream ASCII border capability.

## Theme catalog

### Foundational ASCII frames - preferred

1. **Classic Plus** - `+--[ TITLE ]----------------------------+`; baseline strict-ASCII skin with `(*)`, `[x]`, `[###---]`, and standard bracketed actions.
2. **Twin Rail** - heavy outer `=` rails with lighter inner `-` rules; especially suitable for modal and card shells.
3. **Soft Slash** - `/------\` and `\------/` create a rounded impression without Unicode box drawing.
4. **Dot Matrix** - `.` and `'` corners inspired by printer paper, with sparse dotted separators and quiet progress.
5. **Hash Wall** - `#======#` heavy frames around nested `+---+` controls; strong focus and high-energy presentation.
6. **Star Console** - `*==[ TITLE ]==*` ornaments, `[*]` selection, and `[***---]` progress.
7. **Bracket Engine** - `[+--------------------------------+]`; doubled brackets for actions and bracketed rotating tabs.
8. **Pipe Ledger** - table-first treatment using strong vertical pipes and restrained horizontal rules.
9. **Caret Gate** - `<==[ TITLE ]==>`, `< Submit >` actions, and `>` focus markers.
10. **Underscore Typeform** - heading and input blanks made from `_`, with sparse or absent side borders.

### Terminal and developer culture - deprioritized reference

11. **DOS Setup** - installer chrome, `<Enter=Next>`, `<Esc=Back>`, uppercase section names, `(*)` radio controls, and blocky ASCII progress.
12. **ncurses Dialog** - centered `+--+` modal card, centered actions, and an ASCII shadow made from `:` cells.
13. **Mainframe 3270** - `******` section rails, rigid uppercase panels, columnar labels, and `==>` command prompts.
14. **Teletype** - punched-paper edges, `***` separators, uppercase headings, and end-of-input footers.
15. **BBS Door** - `<*>` ornaments, `[Y]/[N]` prompts, and symmetrical bulletin-board menus.
16. **Man Page** - document-like `NAME`, `SYNOPSIS`, `OPTIONS`, and `REVIEW` sections with minimal outer chrome.
17. **Git Diff** - `@@ STEP 2/4 @@` headers, review rows marked `+`/`-`/`*`, and conflict-inspired validation panels.
18. **Compiler Output** - build-target headings and diagnostic-shaped validation such as `error[E001]: message`.
19. **Debugger Watch** - stack-frame panels, `=>` current row, `(#)` selection, and nested watch-like grouping.
20. **tmux Pane** - pane-split layout plus a bottom status line such as `[1:Profile*] [2:Contact]`.

### Paper, records, and data systems - deprioritized reference

21. **Punched Card** - fixed-column cells, small bracketed date/time segments, and rigid 80-column discipline.
22. **Ledger Book** - account-style panels where sections end in `----` and totals end in `====`.
23. **Spreadsheet Grid** - `+---+---+` tables with row/column coordinates for matrix-like input and review.
24. **Database Table** - query-result review tables, `+===+` header separators, and `noctua>` prompts.
25. **File Cabinet** - staggered folder tabs for rotating field sets, with the active body as the open folder.
26. **Shipping Manifest** - `#--[ MANIFEST ]--#`, stamped labels, package checklists, and barcode-inspired footers.
27. **Boarding Pass** - perforation lines, `PASSENGER`/`GATE`/`SEAT` sections, and a tear-off progress or review stub.
28. **Field Notebook** - punched holes in the left margin, pencil-like rules, and annotated field notes.
29. **Blueprint** - dimension lines `<---------------->`, measurement labels, and a bottom-right title block.
30. **Graph Paper** - lattice borders, dotted intersections, and precise cell alignment for numeric/date input.

### Workflow, navigation, and progress - preferred

31. **Step Rail** - vertical progress rail such as `[x] 1 Profile`, `[>] 2 Contact`, `[ ] 3 Review` beside the active set.
32. **Breadcrumb Wizard** - `[Profile] > Contact > Review` with active and completed crumbs bracketed or checked.
33. **Milestone Line** - `(x)----(>)----( )`, an ASCII replacement for Unicode stepper nodes.
34. **Mission Control** - module panels, `T-2/5` progress, uppercase telemetry labels, and completion banners.
35. **Cockpit Checklist** - `[ON]`/`[off]` booleans, pre-flight review, and boxy warning panels.
36. **Kanban Console** - TODO/DOING/DONE columns where rotating forms behave like moving cards.
37. **Calendar Strip** - compact weekday strips and bracketed calendar cells for date/time-heavy forms.
38. **Packet Tracker** - `(source)-->(relay)-->(destination)` and `[ACK]` progress for file/deployment workflows.
39. **Pipeline Runner** - `[build] => test => deploy` with `[ok]` completed stages and failed-stage validation.
40. **Review Spine** - review-first document with `[EDIT]` tabs, bordered answer rows, signature lines, and submit at the signing point.

### Component-forward themes - preferred

41. **Gauge Cluster** - instrument-panel treatment where numeric controls, sliders, and dense readouts dominate.
42. **Radio Dial** - horizontal choices as tuned frequencies with `(*)`, `( )`, and a `^` tuner marker.
43. **Checkbox Matrix** - multi-selects as true ASCII grids with row and column headings.
44. **Segment Ledger** - bracketed segmented values such as `[2026]-[06]-[01]T[09]:[30]` and `<06>` active segments.
45. **Path Explorer** - file selection as an ASCII tree with `+-` branches, breadcrumbs, and `[x]` selection rows.
46. **Swatchboard** - labeled terminal-color cells using ASCII brackets and `[**]` selected swatches around real color fills.
47. **Vault Door** - heavy `#` security frames, `*`/`#` masks, and `< UNLOCK >` submission for credential flows.
48. **Suggestion Dock** - typeahead suggestions rendered as an attached ASCII drawer beneath the editor.
49. **Triage Console** - validation summaries as incident panels with severity frames and `[ Focus field ]` actions.
50. **Night Owl** - branded `+--[ (o o) NOCTUA ]--+` title frame with a quiet classic-plus interior.

## Production constraint

Strict ASCII rendering is not yet a production capability. Nocterm's `BoxBorder` supports independent top, right, bottom, and left sides, and Nocterm provides horizontal `Divider` and vertical `VerticalDivider` components. `DividerStyle.ascii` renders plain `-` and `|` rules. The narrower limitation is glyph configurability: `BoxBorderStyle` has no ASCII variant, its non-empty styles resolve to fixed Unicode box-drawing glyph sets, and ASCII dividers deliberately do not merge into Unicode tee/corner junctions.

Noctua compounds that limitation by hard-coding particular border styles and marker glyphs inside the field components. A production implementation therefore needs a reusable ASCII glyph/border seam before any of these concepts can affect real interactive components.

## Implementation guidance

1. Implement shared glyph and border primitives first, not 50 separate component layouts.
2. Use foundational themes as broad compatibility baselines.
3. Implement workflow themes primarily in form shells, progress, navigation, validation, and review.
4. Implement component-forward themes only for their strong-fit components and use neutral fallback chrome elsewhere.
5. Keep ambient color independent from ASCII glyph and border choices.
6. Preserve interaction contracts: theming must not change focus order, key ownership, answer types, or submission behavior.

The detailed component-influence matrix and redundancy notes live in [`ascii-theme-component-influence.md`](ascii-theme-component-influence.md).
