---
title: How to build a database migration runner with async submission, cancellation, and retry
description: Run asynchronous validation and success work inside a SingleForm submission pipeline with cancellation and operational error retry.
---

Build a `SingleForm` that runs asynchronous validation and migration work inside the form-owned submission pipeline, displays custom busy status text, allows cancelling pending work, and lets the user retry operational errors with the same fixed submission.

## Prerequisites

- An existing Nocterm app with `package:noctua/noctua.dart` imported.

## Steps

### 1. Customize busy status messages and supply `onCancel`

Configure `validatingMessage`, `processingMessage`, and an `onCancel` hook. Noctua renders a Cancel action only when `onCancel` is provided; activating it logically abandons the pending generation so late completions are ignored:

```dart
SingleForm(
  title: 'Database migration',
  submitLabel: 'Run migration',
  validatingMessage: 'Checking migration plan...',
  processingMessage: 'Applying migration...',
  onCancel: () {
    // Signal your migration client or abort controller if supported.
  },
  validate: (values) async {
    return checkMigrationPlan(values);
  },
  onSuccess: (values) async {
    await applyMigration(
      environment: values['environment'] as String,
      revision: values['target revision'] as String,
    );
    return 'Applied ${values['target revision']} to ${values['environment']}';
  },
  children: [
    const TextInput(label: 'environment', initialValue: 'staging'),
    const TextInput(label: 'target revision', initialValue: '2026_004'),
    ConfirmField(label: 'apply migration', initialValue: 'yes'),
  ],
)
```

### 2. Distinguish validation failures from operational errors

- Return `ValidationFailure` from `validate` for rejected answers (for example, an unknown revision or an unanswered `ConfirmField`).
- Throw an exception from `onSuccess` for transient operational errors (such as a lock timeout or network outage). Noctua surfaces the error and exposes a `[ Retry ]` action that re-runs `onSuccess` with the exact fixed submission captured at Submit.
- Avoid throwing from `validate` for retryable failures: operational errors thrown by `validate` are reported without `[ Retry ]`.

### 3. Preserve answers while work is pending

Answers remain editable while `validate` or `onSuccess` is in flight, and duplicate Submit activations are ignored. If the user edits any field after an operational error, `[ Retry ]` clears so the next Submit captures the updated answers.

## Adapting to your app

- **Silent success**: Return `null` or an empty string from `onSuccess` if you transition to another screen instead of showing inline success chrome.
- **Cooperative cancellation**: Dart futures cannot be force-stopped; pass a cancellation token from `onCancel` to your underlying HTTP or database client when you need server-side abort semantics.

## See also

- [About SingleForm](/explanation/forms/single-form/)
- [About ConfirmField](/explanation/fields/boolean/confirm-field/)
- Verified interaction test in the repository: `test/recipes/database_migration_async_retry_test.dart`
