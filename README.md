# Noctua

<p align="center">
  <img src="assets/logos/png/noctua-logo-25-minimal-terminal.png" alt="Noctua adaptive terminal forms logo" width="900">
</p>

Reusable terminal field components and form composition for [Nocterm](https://pub.dev/packages/nocterm).

Field components own their own editing and answer state. Forms arrange those fields, aggregate their current values by label, and capture one fixed submission when Submit is activated. The package intentionally does not decide whether answers are acceptable; validation rules and side effects belong to the consuming application.

## Features

- Standalone state-owning field components for text, numbers, dates and times, files, colors, choices, and booleans.
- `SingleForm` for presenting all fields together.
- `PaginatedForm` for fixed field-set sequences whose inactive field sets retain state without receiving focus.
- `RotatingForm` for switching among independent named single-form-like bodies through a keyboard- and mouse-navigable name strip; every switch resets the outgoing field set's state.
- Automatic overflow scrolling for tall form bodies, with a persistent scrollbar, focus-following scroll, mouse-wheel input, and navigation-mode scrolling keys.
- Deterministic label-keyed submission maps that include every registered field.
- Presentation helpers such as sections, frames, notes, labels, and help text.

## Installation

Add Noctua to a Dart package:

```sh
dart pub add noctua
```

Noctua requires Dart 3.13.2 or later and depends on
[Nocterm](https://pub.dev/packages/nocterm). In a Nocterm application,
import `package:noctua/noctua.dart` for form components. Import
`package:noctua/themes.dart` separately when using Noctua's certified color
themes.

## Quick Start

Create a `SingleForm`, provide its submit handler, and compose fields by
label:

```dart
import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';

Future<void> main() async {
  await runApp(
    NoctermApp(
      title: 'Contact form',
      theme: TuiThemeData.dark,
      child: SingleForm(
        onSuccess: (values) => 'Hello, ${values['name']}!',
        children: const [TextInput(label: 'name')],
      ),
    ),
  );
}
```

Save as `bin/main.dart` and run with `dart run`. See [Usage](#usage) for
submission, validation, and form composition details.

## Usage

Every form owns its submission pipeline. Activating Submit captures one fixed submission, runs your optional `validate` verdict over it, and then passes the same object to the required `onSuccess` callback. Progress, validation summaries, operational errors, retry, optional cancellation, and success messages render inside the form, so the running TUI never has to exit to report a result:

```dart
import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';

Future<void> main() async {
  await runApp(
    NoctermApp(
      title: 'Example form',
      theme: TuiThemeData.dark,
      child: SingleForm(
        validate: (values) {
          final name = ((values['name'] as String?) ?? '').trim();
          if (name.isEmpty) {
            return const ValidationFailure([
              ValidationIssue(label: 'name', message: 'Name is required.'),
            ]);
          }
          return const ValidationSuccess();
        },
        onSuccess: (values) async {
          await Future<void>.delayed(const Duration(milliseconds: 250));
          return 'Saved ${values['name']}';
        },
        children: const [
          TextInput(label: 'name'),
          CheckboxField(label: 'subscribe'),
        ],
      ),
    ),
  );
}
```

The submission is a label-keyed `Map<String, Object?>` for `SingleForm` and `PaginatedForm`, or a `RotatingFormSubmission` for `RotatingForm`. `validate` and `onSuccess` may be synchronous or asynchronous. `onSuccess` may return a success message; `null`, empty, or whitespace-only messages show no success chrome. `validatingMessage` and `processingMessage` customize the busy status (defaults: `Validating submission...` and `Processing submission...`).

### Validation vs. operational errors

Forms stay validation-agnostic: validation rules and side effects remain application-owned, and Noctua does not depend on a validation library.

- **Validation errors** (`ValidationFailure` with `ValidationIssue`s) keep the form in editing mode. Issues that match a field label expose a keyboard- and mouse-reachable focus action (in `PaginatedForm`, it reveals the field set containing that field). After a submit-initiated failure, edits re-run `feedbackValidator` (or `validate`) to update the feedback without calling `onSuccess`.
- **Operational errors** are exceptions. A throwing `validate` reports an error with no retry. A throwing `onSuccess` offers a `[ Retry ]` action that reruns `onSuccess` with the same fixed submission until the answers change.

Answers stay editable while work is pending, and duplicate Submit activations are ignored. Supplying `onCancel` adds a Cancel action that invalidates the pending work and calls your hook; Noctua cannot force-stop an arbitrary Dart future, so stale completions are simply ignored.

A paginated form uses the same field components inside named field sets. It validates only when Submit is activated on the final field set, and the submission includes every field set:

```dart
PaginatedForm(
  onSuccess: (values) {
    // Handle the complete label-keyed map.
    return null;
  },
  fieldSets: const [
    FieldSet(
      name: 'Profile',
      children: [TextInput(label: 'name')],
    ),
    FieldSet(
      name: 'Contact',
      children: [TextInput(label: 'email')],
    ),
  ],
)
```

Register a live review with the form's `review` property rather than placing it in children. Fixed snapshot reviews belong outside the form; the property accepts only live reviews. `PaginatedForm` appends it as the generated final `Review` step; `SingleForm` and `RotatingForm` place it after the active body. A live `FormReview(showsSubmissionStatus: true)` hosts the submission feedback after its answers and before a review-hosted Submit action; at most one live review per form may opt in. When the review supplies `submitLabel`, the form suppresses its duplicate shell Submit action. Otherwise feedback appears next to the shell's Submit action.

Labels must be unique within a form. Later edits do not mutate an already captured submission.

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
    onSuccess: handleSubmit,
    children: const [TextInput(label: 'name')],
  ),
)
```

See [docs/ascii-themes.md](docs/ascii-themes.md) for composition, nested scopes, neutral fallback, interaction invariants, and the concrete support matrix. The [examples](#examples) below provide runnable forms to wrap in a scope.

## Recipes

For goal-oriented how-to guides covering validation, async submission, live reviews, rotating consoles, generated help, strict ASCII, ambient color theming, overflow scrolling, and external `FormController` state, see [site/src/content/docs/recipes/index.md](site/src/content/docs/recipes/index.md).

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

Run the strict-ASCII examples — a foundational skin with a nested scope override, selective component treatments, and a paginated workflow under an ASCII shell treatment. Each takes a skin (or shell treatment) and an ambient color theme:

```sh
dart run example/ascii_form_example.dart [classicPlus|twinRail|softSlash|dotMatrix|hashWall|starConsole|bracketEngine|pipeLedger|caretGate|underscoreTypeform] [dark|light|nord|dracula|catppuccinMocha|gruvboxDark]
dart run example/ascii_component_treatments_example.dart [classicPlus|twinRail|softSlash|dotMatrix|hashWall|starConsole|bracketEngine|pipeLedger|caretGate|underscoreTypeform] [dark|light|nord|dracula|catppuccinMocha|gruvboxDark]
dart run example/ascii_workflow_example.dart [stepRail|breadcrumbWizard|milestoneLine] [dark|light|nord|dracula|catppuccinMocha|gruvboxDark]
```

Run the paginated structural-theme walkthrough and the Zema-validated array collector:

```sh
dart run example/paginated_structure_theme_example.dart [cardShell|minimal|summaryAside|stepperHeader|modalFrame|inverseBands] [compact|wide|full] [dark|light|nord|dracula|catppuccinMocha|gruvboxDark]
dart run example/array_collector_example.dart [elementCount] [dark|light|nord|dracula|catppuccinMocha|gruvboxDark]
```

Run the practical form examples — one file per form, grouped by form type.

`SingleForm` (unpaginated, all fields in one body):

```sh
dart run example/login_example.dart
dart run example/signup_example.dart
dart run example/contact_example.dart
dart run example/preferences_example.dart
dart run example/search_example.dart
dart run example/dev_environment_setup.dart
dart run example/theme_studio.dart
```

`PaginatedForm` (sequential field-set steps that retain state):

```sh
dart run example/checkout_example.dart
dart run example/onboarding_example.dart
dart run example/event_booking_example.dart
dart run example/survey_example.dart
dart run example/hackathon_registration.dart
dart run example/backup_planner.dart
```

`RotatingForm` (independent named field sets; switching discards the outgoing set's state):

```sh
dart run example/settings_hub_example.dart
dart run example/devops_workflows_example.dart
dart run example/quick_actions_example.dart
dart run example/ops_deploy_console.dart
```

## Development

Clone the repository, install its dependencies, and run the project checks:

```sh
git clone https://github.com/louiss0/noctua.git
cd noctua
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze
dart test
```

CI also compiles every executable in `example/`. To run an individual example,
use `dart run example/<name>.dart` as shown above. Contributions are tested
through the same format, analysis, and test checks in CI; please include tests
when changing behavior.

## Documentation

- [Recipes](site/src/content/docs/recipes/index.md) — task-oriented guides for
  validation, submission, reviews, theming, scrolling, and controllers.
- [ASCII themes](docs/ascii-themes.md) and [ambient color themes](docs/ambient-color-themes.md)
  — theme behavior, available choices, and composition.
- [Releasing](docs/releasing.md) — maintainer release process.

## License

See [LICENSE](LICENSE).
