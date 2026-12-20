---
title: Form philosophy
description: What Noctua's forms do—from building and validating a form with Zema to correcting errors and the broader design philosophy.
---

A Noctua form does four concrete jobs: it arranges labeled field components, manages focus and movement across them, reads every mounted field into one fixed submission when the user activates Submit, and coordinates the submission pipeline that validates and processes that submission.

## 1. Creating a form

Building a form in Noctua follows a straight three-step path: define labeled fields, mount them in a form container, and validate the fixed submission in your application—for example with [Zema](https://pub.dev/packages/zema).

### Step 1: Match field labels to your schema

Every field's `label` becomes its key in the submission map. When you validate with Zema, those labels map directly to the keys of `z.object(...)`:

```dart
import 'package:zema/zema.dart';

final accountSchema = z.object({
  'username': z.string().trim().min(3, message: 'Use at least 3 characters.'),
  'email': z.string().trim().email(message: 'Enter a valid email address.'),
  'port': z.integer().gte(1024, message: 'Use a non-privileged port.'),
});
```

### Step 2: Pick a form container

Wrap your fields in the container whose movement matches the task:

- [SingleForm](/explanation/forms/single-form/) for one continuous body.
- [PaginatedForm](/explanation/forms/paginated-form/) for ordered `FieldSet` steps that keep earlier answers mounted.
- [RotatingForm](/explanation/forms/rotating-form/) for independent named `FieldSet` bodies that reset on switch.

Color selection is independent of that container choice: all three forms resolve ambient colors from `NoctermApp(theme:)` or a `TuiTheme` ancestor, and paginated or rotating field sets can additionally override the active body's colors. See [Themes](/explanation/themes/).

### Step 3: Wire the form's submission pipeline to Zema

Translate Zema's `ZemaResult` into Noctua's non-generic validation verdict. Validation does not transform the submission: when it succeeds, the same fixed map is passed to `onSuccess`.

```dart
SingleForm(
  title: 'Service setup',
  submitLabel: 'Save',
  validate: (values) {
    return switch (accountSchema.safeParse(values)) {
      ZemaSuccess() => const ValidationSuccess(),
      ZemaFailure(:final errors) => ValidationFailure([
        for (final error in errors)
          ValidationIssue(
            path: [error.pathString],
            message: error.message,
            code: error.code,
          ),
      ]),
    };
  },
  onSuccess: (values) async {
    // Runs only after Zema returns zero errors.
    // Save, call a service, write a file, or perform another side effect here.
    return 'Service setup saved.';
  },
  children: const [
    TextInput(label: 'username', placeholder: 'ada', width: 32),
    TextInput(label: 'email', placeholder: 'ada@example.com', width: 32),
    IntegerField(label: 'port', initialValue: 8080),
  ],
);
```

:::caution[Validation verdicts do not carry transformed data]
Zema transformations such as `trim()` affect validation, but they do not rewrite the fixed submission map. If a side effect needs transformed data, parse the same fixed values again inside `onSuccess` and use that output.
:::

:::tip[No schema lock-in]
Zema is not a dependency of Noctua. Any validator—hand-written checks, async API calls, or another schema library—plugs into the same `ValidationSuccess` / `ValidationFailure` verdict contract.
:::

## Reading the behavior captures

The single, paginated, and rotating form explanations each begin with a short looping capture. Read those captures as behavioral evidence, not as demonstrations of color or decoration.

- In the [SingleForm capture](/explanation/forms/single-form/), watch the fields while focus moves. They share one continuous editing session; if the body overflows, focus-following scroll keeps the focused answer visible instead of ending that continuity.
- In the [PaginatedForm capture](/explanation/forms/paginated-form/), watch the typed display name. The user moves forward and then back; the answer is still present because inactive field sets remain mounted.
- In the [RotatingForm capture](/explanation/forms/rotating-form/), watch the typed profile input. The user switches away and then returns; the body has been recreated from its initial configuration because rotation is destructive.

The important contrast is not the motion itself. All three interfaces involve movement. The contrast is what that movement promises about the user's work: shared continuity in a single form, preservation in pagination, and disposal in rotation. The captures use realistic presentation scenarios and distinct certified ambient color themes so each terminal is legible; their colors are presentation choices, not the behavioral lesson.

## 2. Validation and correcting fields

When Submit is activated, the form captures a fixed submission snapshot and runs its submission pipeline. Each form owns exactly one internal pipeline: it asks the application's optional `validate` callback for a verdict and, only after validation succeeds, invokes the application's required `onSuccess` callback. The form coordinates progress, feedback, retry, and cancellation; the validation rules and side effects stay in the application.

- While `validate` returns `ValidationFailure`, the form stays in its editing phase. `onSuccess` does not run.
- Every live answer stays intact inside its field. The user never loses work because one field failed validation.
- `validate` may be synchronous or asynchronous. If it is omitted, validation succeeds immediately.
- `onSuccess` may also be synchronous or asynchronous. Its returned nonblank string is displayed as success feedback.

### How the user finds and fixes errors

1. **Jump straight to the broken field.** `ValidationSummary` lists every `ValidationIssue`. When an issue resolves to a registered field label, it also exposes a `Focus <label>` action backed by the form controller's reveal behavior. Activating it moves focus directly to that field—and in a `PaginatedForm`, automatically switches to the `FieldSet` containing it without disturbing answers on other steps.
2. **Watch errors clear as you type.** After a failed submit, **reactive validation feedback** re-checks live edits with `feedbackValidator` when one is supplied, or with `validate` otherwise. As the user fixes a field, its issue disappears from the summary without running `onSuccess` early.
3. **Submit again to finish.** When validation passes, activating Submit invokes `onSuccess` with a fresh fixed submission.

:::caution[Reactive feedback never auto-submits]
Live re-validation only updates the error display so the user knows when a field is fixed. Completing the form still requires an explicit Submit.
:::

## 3. The broader philosophy

Noctua separates two concerns that form libraries often blur together:

- **Prevent improper keyboard input at the source.** Each field enforces its own input structure—refusing letters in an integer field, invalid calendar dates, or malformed color notation—and **navigation mode** (`navigationChord`, default `Ctrl+X`, with optional `vimNavigation`) keeps form movement keys from colliding with field editing.
- **Make validation the application's choice.** Blocking bad keystrokes is not domain validation. Nullable structured fields emit `null` for blank or incomplete input; non-nullable fields use explicit empty-state contracts rather than becoming `null`. Noctua never decides whether an answer is required or acceptable for your business rules.

Everything else in the form layer supports that split without getting in the way:

- **Shared `FieldSet`s** let `PaginatedForm` and `RotatingForm` share configuration (`name`, `children`, per-set `submitLabel`, `structureTheme`, `width`, `layout`, body-only `theme`, and `ownsSubmitAction`) while the container decides whether switching retains or discards state.
- **Automatic overflow scrolling** keeps tall `SingleForm`, `PaginatedForm`, and `RotatingForm` bodies operable with focus-following scroll. Shell-provided Submit is pinned in single and rotating forms, while paginated Back/Next/Submit already remain in the shell's pagination action region.
- **`F1` generated help** and **[live reviews and fixed receipts](/explanation/forms/live-reviews-and-fixed-receipts/)** give users live guidance and answer summaries without taking state ownership away from the fields. Field components own their help content; applications contribute only a concise `explanation` through the field constructor.
- **Form-owned submission pipelines** keep Submit capture, validation orchestration, feedback, rotating lifetime, and review placement in the component that already owns those interactions, while application callbacks keep ownership of validation rules and side effects.
