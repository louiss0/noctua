---
title: How to build a multi-step release checklist with a live review step
description: Register a FormReview on a PaginatedForm that groups answers by field set, masks secrets, jumps back to edit, and hosts Submit.
---

Build a `PaginatedForm` whose form-registered live `FormReview` becomes the generated final review step. The review groups answers by field set, masks sensitive credentials, provides per-set `Edit` actions that jump back to earlier steps, and hosts both submission status and the final Submit action.

## Prerequisites

- An existing Nocterm app with `package:noctua/noctua.dart` imported.

## Steps

### 1. Define the data-collection field sets

Group related fields into named `FieldSet` steps. Inactive field sets stay mounted so answers survive Back/Next navigation:

```dart
final releaseSet = FieldSet(
  name: 'Release',
  children: [
    const TextInput(label: 'version', initialValue: '1.4.0'),
    Select<String>(
      label: 'channel',
      options: const [
        ChoiceOption(value: 'stable', label: 'Stable', initiallySelected: true),
        ChoiceOption(value: 'beta', label: 'Beta'),
      ],
    ),
  ],
);

const credentialsSet = FieldSet(
  name: 'Credentials',
  children: [
    PasswordInput(label: 'signing key', initialValue: 'topsecret'),
    TextInput(label: 'deployer', initialValue: 'ci-bot'),
  ],
);
```

### 2. Register the review with the form

Pass `FormReview` through the form's `review` property rather than placing it in field-set children. `PaginatedForm` appends it as the generated final `Review` step. Because `submitLabel` is present, the review owns the Submit action and the shell suppresses its duplicate. Enable `fieldSetEditing`, `showsSubmissionStatus`, and `sensitiveLabels` as needed:

```dart
const releaseReview = FormReview(
  heading: 'Release summary',
  fieldSetEditing: true,
  showsSubmissionStatus: true,
  submitLabel: 'Publish release',
  sensitiveLabels: {'signing key'},
);
```

### 3. Compose the `PaginatedForm`

Pass the data-collection field sets and the registered review to `PaginatedForm`. Activating `Publish release` inside `FormReview` captures the complete submission map across every field set, including the unmasked `signing key` value for `onSuccess`:

```dart
PaginatedForm(
  review: releaseReview,
  structureTheme: PaginatedFormStructureTheme.cardShell,
  onSuccess: (values) {
    return 'Published ${values['version']} (${values['channel']})';
  },
  fieldSets: [releaseSet, credentialsSet],
)
```

## Adapting to your app

- **Custom value formatting**: Pass `valueFormatter` to `FormReview` when an answer needs domain formatting (for example, displaying `'v1.4.0'` or formatting durations) without altering the underlying submission map.
- **Single status host**: At most one live `FormReview` per form may set `showsSubmissionStatus: true`.
- **Owned placement**: Forms reject `FormReview` in user-supplied children; always register it with `review:` when it belongs to the form.

## See also

- [Live reviews and fixed receipts](/explanation/forms/live-reviews-and-fixed-receipts/)
- [About PaginatedForm](/explanation/forms/paginated-form/)
- [About PasswordInput](/explanation/fields/text/password-input/)
- Verified interaction test in the repository: `test/recipes/release_checklist_live_review_test.dart`
