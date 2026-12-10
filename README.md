# Noctua

Reusable terminal field components and form composition for [Nocterm](https://pub.dev/packages/nocterm).

Field components own their own editing and answer state. Forms arrange those fields, aggregate their current values by label, and emit one fixed submission map when Submit is activated. The package intentionally does not validate answers; validation and side effects belong to the consuming application.

## Features

- Standalone state-owning field components for text, numbers, dates and times, files, colors, choices, and booleans.
- `SingleForm` for presenting all fields together.
- `PaginatedForm` for fixed field-set sequences whose inactive field sets retain state without receiving focus.
- `RotatingForm` for switching among independent named single-form-like bodies through a keyboard- and mouse-navigable name strip; every switch resets the outgoing field set's state.
- Deterministic label-keyed submission maps that include every registered field.
- Presentation helpers such as sections, frames, notes, labels, and help text.

## Usage

With nocterm's standard stdio backend, `shutdownApp()` exits the Dart process, so code after `await runApp(...)` cannot reliably consume submitted values. Instead, wrap your form in `SubmissionWorkflow` to validate answers, run synchronous or asynchronous operations, show indeterminate progress, surface errors without losing field state, and transition to a host-defined success screen inside the running TUI:

```dart
import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';

Future<void> main() async {
  await runApp(
    NoctermApp(
      title: 'Example form',
      theme: TuiThemeData.dark,
      child: SubmissionWorkflow<Map<String, Object?>, String, String>(
        validate: (values) {
          final name = ((values['name'] as String?) ?? '').trim();
          if (name.isEmpty) {
            return const ValidationFailure([
              ValidationIssue(label: 'name', message: 'Name is required.'),
            ]);
          }
          return ValidationSuccess(name);
        },
        operation: (name) async {
          await Future<void>.delayed(const Duration(milliseconds: 250));
          return 'Saved $name';
        },
        builder: (submit, formController, isBusy) => SingleForm(
          controller: formController,
          onSubmit: submit,
          children: const [
            TextInput(label: 'name'),
            CheckboxField(label: 'subscribe'),
          ],
        ),
      ),
    ),
  );
}
```

### Validation vs. operational errors

Forms remain validation-agnostic: they emit fixed snapshots (`Map<String, Object?>` for `SingleForm` and `PaginatedForm`, or `RotatingFormSubmission` for `RotatingForm`) and never embed validation rules or depend on a validation library.

- **Validation errors** (`ValidationFailure` with `ValidationIssue`s) are returned by your `validate` callback before any side effect runs. Issues that match a field label expose a keyboard- and mouse-reachable focus action (and in `PaginatedForm`, automatically reveal the field set containing that field).
- **Operational errors** (exceptions thrown by `operation` or `validate`) represent workflow/I/O failures rather than invalid answers. When `operation` fails, `SubmissionWorkflow` preserves all form answers and offers a `[ Retry ]` action that reuses the already-validated domain payload.

A paginated form uses the same field components inside named field sets:

```dart
PaginatedForm(
  onSubmit: (values) {
    // Handle the complete label-keyed map.
  },
  fieldSets: const [
    FieldSet(
      name: 'Profile',
      children: [TextInput(label: 'name')],
    ),
    FieldSet(
      name: 'Contact',
      children: [EmailInput(label: 'email')],
    ),
  ],
)
```

Labels must be unique within a form. Later edits do not mutate an already emitted submission map.

### Color theming

The structural theme chooses layout; the ambient color theme chooses colors. `PaginatedForm` exposes no color configuration — supply colors through `NoctermApp(theme:)` or a `TuiTheme` ancestor. The package provides 44 certified ambient color themes as immutable color-only constants in a separate themes library, in addition to Nocterm's 6 compatibility themes:

```dart
import 'package:nocterm/nocterm.dart';
import 'package:noctua/themes.dart';

await runApp(
  NoctermApp(
    theme: tokyoNight,
    child: MyForm(),
  ),
);
```

There is no runtime theme registry; choose a constant directly. See [docs/ambient-color-themes.md](docs/ambient-color-themes.md) for the certified and compatibility theme list, provenance, and audit command. Each structural theme follows a documented semantic color-role mapping; see [docs/paginated_form_color_roles.md](docs/paginated_form_color_roles.md).

### ASCII theming

Strict ASCII rendering is opt-in through `AsciiThemeScope`; without a scope, the existing Unicode compatibility rendering is unchanged. ASCII profiles choose glyphs and selective component/shell treatments only — colors still come from the ambient color theme, structural themes still choose arrangement, and user-supplied text is never rewritten:

```dart
AsciiThemeScope(
  profile: AsciiThemePresets.classicPlus,
  child: SingleForm(
    onSubmit: handleSubmit,
    children: const [TextInput(label: 'name')],
  ),
)
```

See [docs/ascii-themes.md](docs/ascii-themes.md) for composition, nested scopes, neutral fallback, interaction invariants, and the concrete support matrix. The [examples](#examples) below provide runnable forms to wrap in a scope.

## Examples

The form examples keep submission output visible inside the terminal UI. Activate the result screen's Exit action when you are finished; they do not write directly to the terminal while the renderer is active.

Run the minimal example:

```sh
dart run example/noctua_example.dart
```

Run the same developer questionnaire in either form presentation:

```sh
dart run example/questionnaire_example.dart single
dart run example/questionnaire_example.dart paginated
```

Run the paginated registration example with application-owned Zema validation:

```sh
dart run example/registration_example.dart [cardShell|minimal|summaryAside|stepperHeader|modalFrame|inverseBands] [dark|light|nord|dracula|catppuccinMocha|gruvboxDark]
```

Run the rotating form example. Each field set is an independent form: Tab or Shift+Tab to a field-set name action and press Enter or Space, or click a name directly. Switching discards the outgoing field set's state. The example demonstrates per-field-set overrides — Preferences rearranges the shell, and Security applies its own ambient color theme to its body only:

```sh
dart run example/rotating_form_example.dart [minimal|cardShell|modalFrame|inverseBands] [compact|wide|full] [dark|light|nord|dracula|catppuccinMocha|gruvboxDark]
```

Or switch between unrelated mini-workflows — Deploy, Incident, and Retro — each with its own structure theme, width, Submit label, and ambient color theme:

```sh
dart run example/rotating_workflows_example.dart
```

Run the themed `SingleForm` examples. Without a theme argument, the example lists five dark and five light certified ambient color themes; each scenario is a different kind of form with at most five field components:

```sh
dart run example/themed_single_form_examples.dart
dart run example/themed_single_form_examples.dart tokyoNight
dart run example/themed_single_form_examples.dart githubLight
```

Run the practical form examples — one file per form, grouped by form type.

`SingleForm` (unpaginated, all fields in one body):

```sh
dart run example/login_example.dart
dart run example/signup_example.dart
dart run example/contact_example.dart
dart run example/preferences_example.dart
dart run example/search_example.dart
```

`PaginatedForm` (sequential field-set steps that retain state):

```sh
dart run example/checkout_example.dart
dart run example/onboarding_example.dart
dart run example/event_booking_example.dart
dart run example/survey_example.dart
```

`RotatingForm` (independent named field sets; switching discards the outgoing set's state):

```sh
dart run example/settings_hub_example.dart
dart run example/devops_workflows_example.dart
dart run example/quick_actions_example.dart
```
