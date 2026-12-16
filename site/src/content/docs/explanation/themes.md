---
title: Themes
description: Choose certified ambient color themes and apply them to Noctua forms.
---

Noctua separates three independent theming concerns:

- **Ambient color themes** choose semantic colors such as background, surface, primary, error, success, warning, outline, and selection.
- **Structural themes** choose how a form arranges its header, body, controls, and actions. They do not choose colors.
- **ASCII skins** choose printable-ASCII glyphs and control borders. They do not choose colors or rearrange form structure.

This page is about ambient color themes. Noctua provides 44 certified ambient color themes as immutable, color-only `TuiThemeData` constants in `package:noctua/themes.dart`. Nocterm additionally provides six compatibility themes as static members of `TuiThemeData`.

## Use a theme in an application

Import the themes library separately from the form library, choose a constant directly, and pass it to `NoctermApp(theme:)`:

```dart
import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:noctua/themes.dart';

Future<void> main() async {
  await runApp(
    NoctermApp(
      title: 'Release publishing',
      theme: tokyoNight,
      child: SingleForm(
        onSuccess: (values) => 'Published ${values['release name']}',
        children: const [
          TextInput(label: 'release name'),
          CheckboxField(label: 'publish release notes'),
        ],
      ),
    ),
  );
}
```

There is intentionally no runtime theme registry or name lookup. The constant name is the selection mechanism, which keeps theme use type-safe and tree-shakeable.

To scope a theme to part of an application rather than the whole app, wrap that subtree in `TuiTheme`:

```dart
TuiTheme(
  data: rosePine,
  child: SingleForm(
    onSuccess: (values) => null,
    children: const [TextInput(label: 'name')],
  ),
)
```

Fields, form chrome, validation feedback, reviews, and actions resolve their colors from the nearest ambient `TuiTheme`. Noctua forms do not own a separate color palette.

## Use themes with each form

### SingleForm

`SingleForm` is color-blind: it has no per-form color parameter. Supply the ambient color theme through `NoctermApp(theme:)` or a `TuiTheme` ancestor. Its structural theme remains independent: `structureTheme` chooses arrangement, while the ambient theme chooses colors.

```dart
NoctermApp(
  theme: oxocarbon,
  child: SingleForm(
    structureTheme: SingleFormStructureTheme.cardShell,
    onSuccess: (values) => null,
    children: const [TextInput(label: 'project name')],
  ),
)
```

See [About SingleForm](/explanation/forms/single-form/).

### PaginatedForm

`PaginatedForm` also uses the outer ambient theme for its shell, step chrome, and Back/Next/Submit actions. A `FieldSet` may set `theme` to recolor only that step's active body:

```dart
NoctermApp(
  theme: tokyoNight,
  child: PaginatedForm(
    onSuccess: (values) => null,
    fieldSets: [
      const FieldSet(
        name: 'Account',
        children: [TextInput(label: 'account name')],
      ),
      FieldSet(
        name: 'Danger zone',
        theme: rosePine,
        children: const [ConfirmField(label: 'delete workspace')],
      ),
    ],
  ),
)
```

The body-only override does not recolor the pagination shell. This keeps navigation chrome visually stable while allowing a step's content to signal a different context.

See [About PaginatedForm](/explanation/forms/paginated-form/).

### RotatingForm

`RotatingForm` uses the same rule: the navigation shell and name strip always resolve colors from the outer ambient theme, while `FieldSet(theme:)` wraps only the active independent body:

```dart
NoctermApp(
  theme: kanagawaWave,
  child: RotatingForm(
    onSuccess: (submission) => 'Saved ${submission.formName}',
    fieldSets: [
      const FieldSet(
        name: 'Profile',
        children: [TextInput(label: 'display name')],
      ),
      FieldSet(
        name: 'Danger zone',
        theme: rosePine,
        children: const [ConfirmField(label: 'wipe cache')],
      ),
    ],
  ),
)
```

Because rotation is destructive, use body-only themes as workflow identity cues—not as state preservation cues. Switching away still discards the outgoing body's answers.

See [About RotatingForm](/explanation/forms/rotating-form/) and the [themed workspace switcher recipe](/recipes/how-to-build-a-themed-workspace-switcher-with-per-workflow-color-and-layout-overrides/).

## Certified dark themes

- `tokyoNight`
- `tokyoNightMoon`
- `catppuccinFrappe`
- `catppuccinMacchiato`
- `rosePine`
- `rosePineMoon`
- `kanagawaWave`
- `kanagawaDragon`
- `everforestDarkHard`
- `gruvboxMaterialDark`
- `flexokiDark`
- `sonokai`
- `githubDarkDimmed`
- `nightfox`
- `duskfox`
- `oxocarbon`
- `melangeDark`
- `zenbonesDark`
- `andromeda`
- `horizon`
- `poimandres`
- `materialOcean`

## Certified light themes

- `tokyoNightDay`
- `catppuccinLatte`
- `rosePineDawn`
- `everforestLightMed`
- `gruvboxLight`
- `gruvboxMaterialLight`
- `flexokiLight`
- `githubLight`
- `atomOneLight`
- `dayfox`
- `melangeLight`
- `zenbones`
- `poimandresWhite`
- `selenizedLight`
- `alabaster`
- `bauhausLight`
- `farmhouseLight`
- `luminaDuskLight`
- `luminaEspressoLight`
- `ainuAttusLight`
- `xcodeLight`
- `aizomeKamenozoki`

## Nocterm compatibility themes

These themes are inherited unchanged from Nocterm and are available without importing `package:noctua/themes.dart`:

- `TuiThemeData.dark`
- `TuiThemeData.light`
- `TuiThemeData.nord`
- `TuiThemeData.dracula`
- `TuiThemeData.catppuccinMocha`
- `TuiThemeData.gruvboxDark`

## Choosing a theme

Certified constants are immutable and audited for semantic contrast after terminal color quantization, color-vision-deficiency separation, provenance, licensing, uniqueness, and brightness consistency. Corrections or visual refinements are introduced as new constants rather than retroactive changes.

Pick a dark or light constant deliberately for the terminal experience you want to present. If a workflow needs a local emphasis color, prefer a scoped `TuiTheme` or a `FieldSet(theme:)` body override rather than copying color values into application components.
