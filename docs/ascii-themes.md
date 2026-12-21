# ASCII themes

ASCII theming is Noctua's opt-in strict-ASCII visual system. It replaces Noctua-owned Unicode box drawing, markers, progress glyphs, masks, dividers, and default punctuation with printable ASCII while preserving the existing interaction and data contracts.

This page is the user-facing production guide. The older [`ascii-theme-concepts.md`](ascii-theme-concepts.md) catalog remains design/reference material; when it differs from this page, this page describes the committed public model.

## Quick start

Wrap an application, form, or subtree in one `AsciiThemeScope`:

```dart
import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';

await runApp(
  NoctermApp(
    title: 'ASCII form',
    theme: TuiThemeData.dark,
    child: AsciiThemeScope(
      profile: AsciiThemePresets.classicPlus,
      child: SingleForm(
        onSuccess: (values) {
          // Handle the unchanged label-keyed submission map.
          return null;
        },
        children: const [
          TextInput(label: 'name'),
          CheckboxField(label: 'subscribe'),
        ],
      ),
    ),
  ),
);
```

No per-field theme parameters are required. Standalone field components, `SingleForm`, `PaginatedForm`, `RotatingForm`, `FormReview`, `PaginatedFormReview`, `ValidationSummary`, and form-owned submission feedback all resolve the nearest inherited scope.

## Runnable examples

The repository ships three runnable ASCII examples, each taking a skin (or shell treatment) and an ambient color theme. The README's [examples section](../README.md#examples) lists the full inventory; the ASCII-specific ones are:

- `dart run example/ascii_form_example.dart [skin] [theme]` — one universal foundational skin across the form, with a nearer-scope nested override on the final field;
- `dart run example/ascii_component_treatments_example.dart [skin] [theme]` — selective component treatments such as Gauge Cluster over the ordinary skin;
- `dart run example/ascii_workflow_example.dart [stepRail|breadcrumbWizard|milestoneLine] [theme]` — a paginated workflow under an ASCII shell treatment.

Run `dart run example/ascii_form_example.dart` with no arguments to use the Classic Plus default.

## Independent layers

ASCII theming does not replace Noctua's existing color or structural theme axes. The five layers are deliberately separate:

| Layer | Public API | What it owns | What it never owns |
|---|---|---|---|
| ASCII skin | `AsciiSkin`, `AsciiSkins` | Printable-ASCII frame, divider, control-marker, progress, range, mask, tree, swatch, validation, and action glyphs; control-border treatment | Colors, validation rules, behavior, field arrangement |
| ASCII component treatment | `AsciiComponentTreatment` | Selective component-shaped presentation for strong-fit controls | Answer types, focus order, key ownership, option data, state ownership |
| ASCII shell treatment | `AsciiShellTreatment` | Selective workflow, navigation, progress, review, validation, submission, or existing-header branding chrome | Form type conversion, structural targets, submission semantics |
| Structural theme | `SingleFormStructureTheme`, `PaginatedFormStructureTheme`, `RotatingFormStructureTheme` | Arrangement and placement of shell chrome | Palettes and ASCII glyph identity |
| Ambient color theme | `TuiThemeData` through `NoctermApp(theme:)` or `TuiTheme` | All colors | Glyph choice, control arrangement, ASCII treatment selection |

An `AsciiThemeProfile` combines only the first three ASCII layers. It is not a color theme and not a structural theme.

## Compose a profile

A profile contains:

- exactly one ordinary `AsciiSkin` (Classic Plus when omitted);
- zero or more `AsciiComponentTreatment` values; and
- zero or one `AsciiShellTreatment`.

```dart
final profile = AsciiThemeProfile(
  skin: AsciiSkins.softSlash,
  componentTreatments: const [
    AsciiComponentTreatment.segmentLedger,
  ],
  shellTreatment: AsciiShellTreatment.stepRail,
);
```

Profile data is immutable. The constructor defensively copies the treatment list, rejects duplicate treatments, and rejects treatments that claim the same visual anatomy. For example, `AsciiComponentTreatment.radioDial` and `AsciiComponentTreatment.cockpitChecklist` cannot be combined because both own confirm-control presentation. `AsciiComponentTreatment.checkboxMatrix` and `AsciiComponentTreatment.cockpitChecklist` can coexist because matrix arrangement and boolean state-row treatment are separate surfaces.

`AsciiThemePresets` provides named compositions for common catalog concepts. A narrow preset uses Classic Plus as its ordinary neutral skin, but that is only a default composition. You can pair the same treatment with another skin explicitly:

```dart
final reviewOnHashWall = AsciiThemeProfile(
  skin: AsciiSkins.hashWall,
  shellTreatment: AsciiShellTreatment.reviewSpine,
);
```

## Compatibility mode and strict scope

When no `AsciiThemeScope` exists, Noctua is in Unicode compatibility mode. Existing Unicode rendering is unchanged; applications do not need migration or opt-out flags.

Inside a scope, strict ASCII applies to **Noctua-owned chrome and default library punctuation**: frames, dividers, focus markers, selection markers, range tracks, progress meters, step markers, default password/review masks, default compact-select ellipsis punctuation, validation bullets, action delimiters, and shell status chrome.

Strict ASCII does **not** rewrite user- or host-supplied content. The following are preserved exactly, including Unicode:

- field labels and field-set names;
- option labels, option descriptions, confirmation words, and placeholder text supplied by the application;
- descriptions, help text, validation messages, submission messages, and review headings;
- file paths, directory names, typed input, initial values, answers, and submission-map keys and values;
- explicitly supplied masks or punctuation, such as a custom `PasswordInput.obscuringCharacter` or a review `maskedValue`;
- messages returned by submission callbacks.

For example, a label such as `naïve 雪`, an option such as `São Paulo`, and a path such as `/home/ada/文档` remain unchanged in ASCII mode. Consequently, a strict-ASCII form can still contain Unicode when the user or application supplied Unicode; Noctua does not transliterate, normalize, or scan away that text.

## Nested scopes

The nearest inherited scope wins. A nested scope affects only its descendants, so a field-set body or smaller subtree can use a different profile without changing the outer shell:

```dart
AsciiThemeScope(
  profile: AsciiThemePresets.classicPlus,
  child: PaginatedForm(
    onSuccess: handleSubmit,
    fieldSets: [
      const FieldSet(
        name: 'Profile',
        children: [TextInput(label: 'name')],
      ),
      FieldSet(
        name: 'Security',
        children: [
          AsciiThemeScope(
            profile: AsciiThemePresets.vaultDoor,
            child: const PasswordInput(label: 'passphrase'),
          ),
        ],
      ),
    ],
  ),
)
```

This inherited-scope nesting is the intended composition mechanism. There is no separate field-set-specific ASCII override API.

## Neutral fallback

Selective support is intentional. When a treatment does not fit a component, orientation, form type, structural surface, or available width, the affected surface uses **neutral ASCII fallback** rather than forcing a misleading metaphor.

Neutral fallback means ordinary strict-ASCII chrome from the profile's `skin`:

- Classic Plus when the profile uses the default skin;
- the explicitly composed ordinary skin (for example Soft Slash or Hash Wall) when one was supplied.

Fallback remains ASCII and remains interactive. Examples include a vertical `Select` under Radio Dial, a `RotatingForm` under Kanban Console, a picker that has no honest hierarchy beyond the current directory, a checkbox matrix that cannot fit its options honestly, and a shell treatment whose required title or progress surface does not exist.

## Interaction invariants

ASCII theming is visual-only. It never changes:

- answer types or answer values;
- field registration or state ownership;
- focus order or Tab traversal;
- key ownership or control-specific keyboard contracts;
- validation contracts, validation timing, or validation ownership;
- submission-map keys, ordering, or callback order;
- paginated state retention or rotating destructive switching;
- structural target semantics;
- file-picker navigation or color/selection behavior already supplied by a component.

Focus must remain visible through shape or glyph treatment as well as ambient color. Small terminals continue to use the existing clipping, scrolling, and layout responsibilities; a treatment must not remove required actions or make focus unreachable.

## Foundational universal skins

The ten foundational skins are universal because they substitute generalized glyphs and control frames rather than imposing a narrow component metaphor. Each is available as an `AsciiSkins` value and as a profile preset containing only that skin.

| Skin | Skin constant | Profile preset | Distinctive treatment |
|---|---|---|---|
| Classic Plus | `AsciiSkins.classicPlus` | `AsciiThemePresets.classicPlus` | `+`, `-`, `|`, `[x]`, `(*)`, bracketed actions |
| Twin Rail | `AsciiSkins.twinRail` | `AsciiThemePresets.twinRail` | heavier `=` outer rails with lighter inner rules |
| Soft Slash | `AsciiSkins.softSlash` | `AsciiThemePresets.softSlash` | slash-shaped corners |
| Dot Matrix | `AsciiSkins.dotMatrix` | `AsciiThemePresets.dotMatrix` | sparse printer-like dotted rules |
| Hash Wall | `AsciiSkins.hashWall` | `AsciiThemePresets.hashWall` | heavy `#` shell frames and emphasis |
| Star Console | `AsciiSkins.starConsole` | `AsciiThemePresets.starConsole` | star-oriented selection and progress |
| Bracket Engine | `AsciiSkins.bracketEngine` | `AsciiThemePresets.bracketEngine` | bracket-forward chrome and doubled action brackets |
| Pipe Ledger | `AsciiSkins.pipeLedger` | `AsciiThemePresets.pipeLedger` | vertical-pipe ledger rows and side rails |
| Caret Gate | `AsciiSkins.caretGate` | `AsciiThemePresets.caretGate` | `<`- and `>`-oriented actions and delimiters |
| Underscore Typeform | `AsciiSkins.underscoreTypeform` | `AsciiThemePresets.underscoreTypeform` | understated underline-only blanks |

## Component support matrix

All 18 public field component classes receive universal skin chrome. This table expands the broad families from the design influence matrix into concrete public class names:

| Field group | Public classes | Universal skin coverage |
|---|---|---|
| Text-like | `TextInput`, `MultilineTextInput`, `PasswordInput` | input frames, focused frames, default masks, suggestion-list chrome, placeholder/default punctuation |
| Numeric | `IntegerInput`, `DecimalInput`, `IntegerField`, `DecimalField` | frames, alignment/readout chrome, stepper delimiters, range brackets/fill/empty/knob glyphs |
| Date/time | `DateField`, `TimeField` | segment delimiters, separators, fixed-width blanks, active-segment emphasis |
| File | `SingleFilePickerField`, `MultiFilePickerField` | input/picker frames, list markers, selection markers, picker instructions, tree glyphs where applicable |
| Color | `ColorInput`, `ColorPaletteField` | input frame, swatch preview, palette-grid dividers, selected-swatch markers |
| Choice | `Select`, `MultiSelect` | configurable radio, checkbox, bullet, arrow, and star markers; focus markers; option-list frames |
| Boolean | `CheckboxField`, `SwitchField`, `ConfirmField` | boolean state markers, confirm markers, focus treatment |

In the treatment matrix below:

- **Strong** means the treatment owns a meaningful component-shaped surface.
- **Limited** means restrained or conditional influence only.
- **Neutral** means the surface uses neutral ASCII fallback.

| Treatment | Strong-fit public classes | Limited or conditional public classes | Important weak fits and fallback behavior |
|---|---|---|---|
| Gauge Cluster (`AsciiComponentTreatment.gaugeCluster`) | `IntegerField`, `DecimalField` | `IntegerInput` and `DecimalInput` may receive restrained readout/alignment treatment only; they must not pretend to be gauges | All non-numeric fields use neutral fallback |
| Radio Dial (`AsciiComponentTreatment.radioDial`) | `Select` with `horizontal: true`, `ConfirmField` | No fake spatial tuner is added to other single-choice presentations | Vertical `Select`, `MultiSelect`, and `CheckboxField` use neutral fallback rather than a radio-dial metaphor |
| Checkbox Matrix (`AsciiComponentTreatment.checkboxMatrix`) | Vertical `MultiSelect` option arrangements | `CheckboxField` remains a concise row rather than becoming a matrix | Horizontal groups, too few options, options with descriptions, difficult terminal-width labels, insufficient width, radio controls, and confirm controls fall back |
| Segment Ledger (`AsciiComponentTreatment.segmentLedger`) | `DateField`, `TimeField` | None needed; both segmented civil-value controls are strong fits | Non-date/time fields use neutral fallback |
| Path Explorer (`AsciiComponentTreatment.pathExplorer`) | `SingleFilePickerField`, `MultiFilePickerField` | No typed-path inputs remain in the catalog | Non-file fields use neutral fallback. Pickers shape the honestly loaded current-directory listing as branches; they do not invent recursive descendants |
| Swatchboard (`AsciiComponentTreatment.swatchboard`) | `ColorPaletteField` | `ColorInput` receives restrained swatch-preview framing | Non-color fields use neutral fallback |
| Vault Door (`AsciiComponentTreatment.vaultDoor`) | `PasswordInput` | None; ordinary `TextInput` remains neutral even when it contains a token or secret | All non-password fields use neutral fallback. The exact secret text is unchanged |
| Suggestion Dock (`AsciiComponentTreatment.suggestionDock`) | `TextInput` and `MultilineTextInput` when `suggestions` are configured | None | Controls without suggestions use neutral fallback |
| Cockpit Checklist (`AsciiComponentTreatment.cockpitChecklist`) | `CheckboxField`, `SwitchField`, `ConfirmField` | `MultiSelect` may use checklist-style state rows where that surface fits, but they do not become switches | Text, file, color, numeric, and date/time fields use neutral fallback. When composed with Checkbox Matrix, arrangement remains matrix-owned |
| Calendar Strip (`AsciiComponentTreatment.calendarStrip`) | `DateField` | None for `TimeField`; that control use segmented treatment only when Segment Ledger is composed, otherwise neutral ASCII treatment | Non-date fields and time-only surfaces use neutral or segmented fallback rather than a fake strip |

Checkbox Matrix arranges the existing flat option list into columns. It does not add row/column answer data, infer matrix axes from labels, or change selection order. User-supplied Unicode option labels are preserved; if their terminal-width behavior makes an honest fixed grid unavailable, the control falls back instead of rewriting the labels.

## Shell and workflow support matrix

Shell treatments are selective. They do not convert a `SingleForm` into a wizard, convert a `RotatingForm` into a paginated form, create cross-field-set persistence, or invent host workflow metadata.

Statuses in this matrix mean:

- **Strong**: the treatment has a meaningful public surface.
- **Limited**: the treatment appears only where an existing structural or workflow surface supports it honestly.
- **Neutral**: the surface uses neutral ASCII fallback.

| Shell treatment | `SingleForm` | `PaginatedForm` | `RotatingForm` | Reviews | `ValidationSummary` | Submission feedback |
|---|---|---|---|---|---|---|
| Step Rail (`AsciiShellTreatment.stepRail`) | Neutral | **Strong**: paginated done/current/upcoming rail | Neutral: rotating switching is not linear progress | Neutral | Neutral | Neutral |
| Breadcrumb Wizard (`AsciiShellTreatment.breadcrumbWizard`) | Neutral | **Strong**: paginated completed/current/upcoming crumbs | Neutral | Neutral | Neutral | Neutral |
| Milestone Line (`AsciiShellTreatment.milestoneLine`) | Neutral | **Strong**: compact paginated stepper readout | Neutral | Neutral | Neutral | Neutral |
| Mission Control (`AsciiShellTreatment.missionControl`) | Neutral | **Limited**: module heading and counters where the structural theme exposes those surfaces | **Limited**: module-style title on an existing modal title surface; no positional counter is implied | Neutral | Neutral | **Strong**: operational status, failure, cancellation, retry, and completion chrome |
| Packet Tracker (`AsciiShellTreatment.packetTracker`) | Neutral | Neutral | Neutral | Neutral | Neutral | **Strong**: re-frames the real edit/validate/process/done lifecycle in transfer vocabulary; it never invents hop or acknowledgement metadata that the host does not supply |
| Pipeline Runner (`AsciiShellTreatment.pipelineRunner`) | Neutral | Neutral | Neutral | Neutral | Neutral | **Strong**: validation/processing/success/error-retry lifecycle chrome using the form's real submission-pipeline phases |
| Kanban Console (`AsciiShellTreatment.kanbanConsole`) | Neutral | **Limited**: honest done/current/upcoming stage readouts for linear pagination | Neutral: rotating navigation is destructive and must not imply retained card state | Neutral | Neutral | Neutral |
| Review Spine (`AsciiShellTreatment.reviewSpine`) | Neutral shell | Neutral shell | Neutral shell | **Strong** for attrs and editable reviews: attrs rows, grouping, edit affordances, sensitive masks, decorative signature chrome, and optional submit placement; JSON uses neutral fallback | Neutral | Neutral |
| Triage Console (`AsciiShellTreatment.triageConsole`) | Neutral shell | Neutral shell | Neutral shell | Neutral | **Strong**: issue-count frame, issue markers, and focus-invalid-field chrome | **Strong** for validation feedback surfaces; lifecycle progress itself remains neutral unless another workflow surface honestly supports it |
| Night Owl (`AsciiShellTreatment.nightOwl`) | **Limited**: brands an existing title/header surface | **Limited**: brands an existing field-set/header/modal title surface | **Limited**: brands an existing modal title surface | Neutral | Neutral | Neutral |

Night Owl never creates a new required title surface merely to display branding. Step Rail, Breadcrumb Wizard, Milestone Line, and Kanban Console are meaningful only where paginated done/current/upcoming semantics exist. Review Spine's signature line is decorative chrome, never a field, answer, or submitted value. Review Spine preserves attrs `key = value` grammar instead of substituting ledger `key | value` rows, and JSON review presentation uses neutral ASCII fallback; success text comes only from the message returned by `onSuccess`.

## Color and structural composition

ASCII profiles contain no palettes. Colors continue to come only from ambient `TuiThemeData`:

```dart
NoctermApp(
  theme: TuiThemeData.nord,
  child: AsciiThemeScope(
    profile: AsciiThemePresets.stepRail,
    child: MyPaginatedForm(),
  ),
)
```

The same ASCII profile can be used with a dark or light ambient color theme. Conversely, the same structural theme can be used with or without ASCII scope. Structural themes still decide arrangement such as card shells, modal frames, summary asides, inverse bands, stepper headers, width, padding, and action placement. ASCII treatments adapt or replace chrome inside those arrangements when the result is honest; otherwise they fall back.

## Design references

- [`ascii-theme-concepts.md`](ascii-theme-concepts.md) — the original 50-concept design catalog. It is reference material, not the production API contract.
- [`ambient-color-themes.md`](ambient-color-themes.md) — the independent ambient color theme catalog.
- [`adr/0003-ascii-theme-separation.md`](adr/0003-ascii-theme-separation.md) — the architectural decision record for the layered model.
