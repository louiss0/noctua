---
title: How to build a server connection form with reactive validation
description: Validate a SingleForm submission, jump from validation issues to fields, and update reactive validation feedback as the user edits.
---

Build a `SingleForm` that validates host, port, and token values on Submit, lets the user jump directly from any validation issue to its field, and updates reactive validation feedback as the user edits without calling `onSuccess`.

## Prerequisites

- An existing Nocterm app with `package:noctua/noctua.dart` imported.

## Steps

### 1. Write a pure validation function returning a validation verdict

Inspect the fixed submission map and return `ValidationSuccess` or `ValidationFailure` with one `ValidationIssue` per offending field label:

```dart
ValidationResult validateServerConnection(Map<String, Object?> values) {
  final issues = <ValidationIssue>[];
  final host = ((values['host'] as String?) ?? '').trim();
  final port = values['port'] as int?;
  final token = (values['token'] as String?) ?? '';

  if (host.isEmpty) {
    issues.add(
      const ValidationIssue(label: 'host', message: 'Host is required.'),
    );
  }
  if (port == null || port < 1 || port > 65535) {
    issues.add(
      const ValidationIssue(
        label: 'port',
        message: 'Port must be between 1 and 65535.',
      ),
    );
  }
  if (token.length < 6) {
    issues.add(
      const ValidationIssue(
        label: 'token',
        message: 'Token must be at least 6 characters.',
      ),
    );
  }

  return issues.isEmpty
      ? const ValidationSuccess()
      : ValidationFailure(issues);
}
```

### 2. Wire `validate` and `feedbackValidator` on `SingleForm`

Pass the validator to `validate` (run when Submit is activated) and to `feedbackValidator` (re-run on every edit after a submit-initiated failure). Use `IntegerInput` so non-integer text is structurally prevented before submission:

```dart
SingleForm(
  title: 'Server connection',
  submitLabel: 'Connect',
  validate: validateServerConnection,
  feedbackValidator: validateServerConnection,
  onSuccess: (values) {
    return 'Connected to ${values['host']}:${values['port']}';
  },
  children: const [
    TextInput(label: 'host', placeholder: 'db.internal'),
    IntegerInput(label: 'port', initialValue: '5432'),
    PasswordInput(label: 'token'),
    CheckboxField(label: 'use tls', initialValue: true),
  ],
)
```

### 3. Let the user resolve issues and resubmit

- When Submit fails, Noctua keeps the form in editing mode and renders a focusable jump action for each `ValidationIssue` whose `label` matches a field.
- As the user fixes `host` and `token`, reactive validation feedback clears resolved issues in place without invoking `onSuccess`.
- Activating `Connect` again captures a fresh submission map and invokes `onSuccess` once validation succeeds.

## Adapting to your app

- **Expensive checks on Submit only**: If `validate` performs a network check (such as testing connectivity), pass a fast synchronous subset to `feedbackValidator` so edits stay responsive.
- **Cross-field issues**: Omit `label` on `ValidationIssue` when a rule spans multiple fields; the issue still renders in the summary without a single-field focus target.

## See also

- [About SingleForm](/explanation/forms/single-form/)
- [About IntegerInput](/explanation/fields/numeric/integer-input/)
- Verified interaction test in the repository: `test/recipes/server_connection_reactive_validation_test.dart`
