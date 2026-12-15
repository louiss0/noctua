---
title: How to build a multi-step release checklist with a live review step
description: Add a FormReview field set to a PaginatedForm that groups answers by field set, masks secrets, jumps back to edit, and hosts Submit.
---

Build a `PaginatedForm` whose final field set renders a live `FormReview` grouped by field set, masks sensitive credentials, provides per-set `Edit` actions that jump back to earlier steps, and hosts both submission status and the final Submit action.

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

### 2. Add a final `FieldSet` that owns Submit and hosts `FormReview`

Set `ownsSubmitAction: true` on the review `FieldSet` so the form shell suppresses its own Submit action while the review step is active. Enable `fieldSetEditing`, `showsSubmissionStatus`, `submitLabel`, and `sensitiveLabels` on `FormReview`:

```dart
const reviewSet = FieldSet(
  name: 'Review',
  ownsSubmitAction: true,
  children: [
    FormReview(
      heading: 'Release summary',
      fieldSetEditing: true,
      showsSubmissionStatus: true,
      submitLabel: 'Publish release',
      sensitiveLabels: {'signing key'},
    ),
  ],
);
```

### 3. Compose the `PaginatedForm`

Pass all three field sets to `PaginatedForm`. Activating `Publish release` inside `FormReview` captures the complete submission map across every field set, including the unmasked `signing key` value for `onSuccess`:

```dart
PaginatedForm(
  structureTheme: PaginatedFormStructureTheme.cardShell,
  onSuccess: (values) {
    return 'Published ${values['version']} (${values['channel']})';
  },
  fieldSets: [releaseSet, credentialsSet, reviewSet],
)
```

## Adapting to your app

- **Custom value formatting**: Pass `valueFormatter` to `FormReview` when an answer needs domain formatting (for example, displaying `'v1.4.0'` or formatting durations) without altering the underlying submission map.
- **Single status host**: At most one live `FormReview` per form may set `showsSubmissionStatus: true`.

## See also

- [About PaginatedForm](/explanation/forms/paginated-form/)
- [About PasswordInput](/explanation/fields/text/password-input/)
- Verified interaction test in the repository: `test/recipes/release_checklist_live_review_test.dart`
