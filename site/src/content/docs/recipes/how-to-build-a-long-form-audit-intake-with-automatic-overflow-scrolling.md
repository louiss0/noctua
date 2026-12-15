---
title: How to build a long-form audit intake with automatic overflow scrolling
description: Arrange a tall SingleForm with FormLayout and FormNote so the scrollable body region follows focus while Submit stays pinned.
---

Build a tall `SingleForm` organized with `FormNote` headings and `FormLayout` so that when terminal height is tight, Noctua automatically clips the overflowing body into a scrollable body region with focus-following scroll while keeping Submit in a pinned submit region.

## Prerequisites

- An existing Nocterm app with `package:noctua/noctua.dart` imported.

## Steps

### 1. Organize the form body with `FormNote` headings and `FormLayout`

Place `FormNote` components between groups of fields for non-interactive section guidance — notes add no answer keys and no `Tab` stops. Configure `FormLayout` for consistent padding, vertical spacing, and Submit alignment:

```dart
SingleForm(
  title: 'Audit intake',
  submitLabel: 'File audit',
  structureTheme: SingleFormStructureTheme.cardShell,
  layout: const FormLayout(
    padding: EdgeInsets.symmetric(horizontal: 2, vertical: 1),
    spacing: 1,
    actionAlignment: MainAxisAlignment.end,
  ),
  onSuccess: (values) => 'Filed audit for ${values['system']}',
  children: const [
    FormNote('Complete every section before filing.', label: 'Scope'),
    TextInput(label: 'system', initialValue: 'billing-api'),
    TextInput(label: 'owner', initialValue: 'payments-team'),
    TextInput(label: 'environment', initialValue: 'production'),
    TextInput(label: 'ticket', initialValue: 'SEC-402'),
    FormNote('Provide evidence links and sign-off details.', label: 'Evidence'),
    TextInput(label: 'log archive', initialValue: 's3://audit/402'),
    TextInput(label: 'reviewer', initialValue: 'auditor-1'),
    CheckboxField(label: 'controls verified', initialValue: true),
  ],
)
```

### 2. Rely on automatic overflow behavior

When the form receives bounded height smaller than its natural body height:

- Noctua wraps the body in a scrollable body region with a persistent scrollbar — do not wrap `SingleForm` in an outer scroll view.
- `File audit` stays visible in the pinned submit region at the bottom of the shell.
- Moving focus with `Tab` / `Shift+Tab` triggers focus-following scroll so the active field always scrolls into view.
- Mouse-wheel input and navigation-mode scrolling keys also scroll the body without losing focus.

## Adapting to your app

- **Paginated and rotating forms**: `PaginatedForm` and `RotatingForm` apply the same automatic overflow scrolling to the active field set, resetting vertical scroll to the top whenever another field set becomes active.
- **Disabling automatic gaps**: Pass `FormLayout(spacing: null)` if you manage spacing manually with `SizedBox` children.

## See also

- [About SingleForm](/explanation/forms/single-form/)
- Verified interaction test in the repository: `test/recipes/audit_intake_overflow_scrolling_test.dart`
