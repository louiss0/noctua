# Noctua

![Noctua adaptive terminal forms logo](assets/logos/png/noctua-logo-25-minimal-terminal.png)

Reusable terminal field components and form composition for [Nocterm](https://pub.dev/packages/nocterm).

Field components own their own editing and answer state. Forms arrange those fields, aggregate their current values by label, and capture one fixed submission when Submit is activated. The package intentionally does not decide whether answers are acceptable; validation rules and side effects belong to the consuming application.

## Features

- Standalone state-owning field components for text, numbers, dates and times, files, colors, choices, transfers, and booleans.
- [`SingleForm`](https://noctua-docs.onrender.com/explanation/forms/single-form/) for presenting all fields together.
- [`PaginatedForm`](https://noctua-docs.onrender.com/explanation/forms/paginated-form/) for fixed field-set sequences whose inactive field sets retain state without receiving focus.
- [`RotatingForm`](https://noctua-docs.onrender.com/explanation/forms/rotating-form/) for switching among independent named single-form-like bodies through a keyboard- and mouse-navigable name strip; every switch resets the outgoing field set's state.
- Automatic overflow scrolling for tall form bodies, with a persistent scrollbar, focus-following scroll, mouse-wheel input, and navigation-mode scrolling keys.
- Deterministic label-keyed submission maps that include every registered field.
- Component-owned `F1` generated help: every catalog field explains its own behavior, restrictions, and keys through a fixed help contract, and forms arrange, wrap, scroll, and anchor that content.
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

Register a live review with the form's `review` property rather than placing it in children. Fixed snapshot reviews belong outside the form; the property accepts only live reviews. `SingleForm` and `RotatingForm` accept `FormReview`, which defaults to canonical JSON presentation and also offers static `FormReviewPresentation.attrs`. `PaginatedForm` appends a `PaginatedFormReview` as the generated final `Review` step; its `PaginatedFormReviewPresentation` supports `json` (default), `attrs`, and `editable` correction rows grouped by field set. A live review with `showsSubmissionStatus: true` hosts the submission feedback after its answers and before a review-hosted Submit action; at most one live review per form may opt in. When the review supplies `submitLabel`, the form suppresses its duplicate shell Submit action. Otherwise feedback appears next to the shell's Submit action. Row builders, value formatters, grouping callbacks, empty markers, and field display-formatting hooks are removed. See [live reviews and fixed receipts](https://noctua-docs.onrender.com/explanation/forms/live-reviews-and-fixed-receipts/).

Labels must be unique within a form. Later edits do not mutate an already captured submission.

### Generated help

Press `F1` in any form to open the modal generated-help surface while the form stays mounted. Field entries come first — each with a stable heading, an Explanation slot, and a Keys slot — followed by fixed form-shell reference material (navigation mode, traversal, submission, pagination, rotating destructive switching, and help dismissal). Help opens with the focused field's entry near the top of the viewport, wraps to the terminal width, scrolls vertically, and keeps Close reachable.

Field components own their help content. Applications contribute only a concise, field-specific `explanation` through the field constructor; it is trimmed, composed after the built-in explanation, and never controls help structure, styling, or layout:

```dart
SingleForm(
  onSuccess: (values) => 'Saved ${values['name']}',
  children: const [
    TextInput(
      label: 'name',
      explanation: 'Lowercase letters, digits, and hyphens only.',
    ),
    IntegerField(label: 'retries', minimum: 0, maximum: 5),
  ],
)
```

Custom fields that do not override `fieldHelp` receive a fallback entry generated from their registered label and control kind; custom fields may override `fieldHelp` to describe an unusual editing model through the same fixed slots. Forms no longer accept host help sections or label-keyed hints, and standalone fields do not host their own `F1` surface. Inline `FieldHelpText` remains available for persistent visible guidance in the form body. See [`docs/adr/0010-component-owned-generated-help.md`](docs/adr/0010-component-owned-generated-help.md).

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

There is no runtime theme registry; choose a constant directly. Browse the [Noctua documentation](https://noctua-docs.onrender.com/) for form and field guides.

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

See the [strict ASCII diagnostics recipe](https://noctua-docs.onrender.com/recipes/how-to-build-a-legacy-terminal-diagnostics-form-in-strict-ascii/) for a practical ASCII-themed form.

## Recipes

For goal-oriented how-to guides covering validation, async submission, live reviews, rotating consoles, generated help, strict ASCII, and overflow scrolling, browse the [Noctua recipes](https://noctua-docs.onrender.com/recipes/).

## Fields

Noctua fields own their editing state and expose answers through their labels.
Choose a field type below for its behavior, keyboard interaction, and value
shape:

- **Text:** [`TextInput`](https://noctua-docs.onrender.com/explanation/fields/text/text-input/)
  for single-line text, [`MultilineTextInput`](https://noctua-docs.onrender.com/explanation/fields/text/multiline-text-input/)
  for longer text, and [`PasswordInput`](https://noctua-docs.onrender.com/explanation/fields/text/password-input/)
  for masked secrets.
- **Choice:** [`Select`](https://noctua-docs.onrender.com/explanation/fields/choice/select/)
  for one option and [`MultiSelect`](https://noctua-docs.onrender.com/explanation/fields/choice/multi-select/)
  for multiple options.
- **Transfer:** `TransferField` distributes options across ordered named
  lists and emits a complete partition map. Keyboard users can build a global
  batch and choose its destination; mouse users can drag rows or marked
  batches onto visible list columns with a following terminal-cell ghost.
  `TransferField.modal` edits the same model through a form-owned modal
  surface that fills the form's allocated region.
- **Boolean:** [`CheckboxField`](https://noctua-docs.onrender.com/explanation/fields/boolean/checkbox-field/),
  [`ConfirmField`](https://noctua-docs.onrender.com/explanation/fields/boolean/confirm-field/),
  and [`SwitchField`](https://noctua-docs.onrender.com/explanation/fields/boolean/switch-field/)
  cover checked, confirmed, and toggle-style answers.
- **Numbers:** [`IntegerInput`](https://noctua-docs.onrender.com/explanation/fields/numeric/integer-input/)
  and [`DecimalInput`](https://noctua-docs.onrender.com/explanation/fields/numeric/decimal-input/)
  accept typed numeric input; [`IntegerField`](https://noctua-docs.onrender.com/explanation/fields/numeric/integer-field/)
  and [`DecimalField`](https://noctua-docs.onrender.com/explanation/fields/numeric/decimal-field/)
  provide bounded numeric controls.
- **Date and time:** [`DateField`](https://noctua-docs.onrender.com/explanation/fields/date-time/date-field/)
  and [`TimeField`](https://noctua-docs.onrender.com/explanation/fields/date-time/time-field/)
  provide typed calendar and time values.
- **Files:** [`SingleFilePickerField`](https://noctua-docs.onrender.com/explanation/fields/file/single-file-picker-field/)
  selects one path; [`MultiFilePickerField`](https://noctua-docs.onrender.com/explanation/fields/file/multi-file-picker-field/)
  selects multiple.
- **Color:** [`ColorInput`](https://noctua-docs.onrender.com/explanation/fields/color/color-input/)
  accepts a color value; [`ColorPaletteField`](https://noctua-docs.onrender.com/explanation/fields/color/color-palette-field/)
  selects from a palette.

For the complete field overview, see the [field component guide](https://noctua-docs.onrender.com/explanation/fields/).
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

## License

See [LICENSE](LICENSE).
