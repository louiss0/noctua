---
title: Live reviews and fixed receipts
description: Understand when to register a live FormReview with a form and when to render FormReview.fixed outside the form.
---

`FormReview` has two modes. They share row formatting, grouping, masking, and empty-value presentation, but they have different ownership contracts:

| Mode | Construction | Data source | Correct placement | Purpose |
| --- | --- | --- | --- | --- |
| Live review | `FormReview(...)` | Live fields visible through the enclosing form scope or an explicit controller | Register with the form's `review` property | Let the user inspect, correct, and submit current answers |
| Fixed receipt | `FormReview.fixed(values: ...)` | An immutable map captured earlier | Render outside the form, wherever the host chooses | Show a receipt, audit snapshot, or previously submitted result |

Choosing the wrong mode creates either stale editing UI or an invalid form configuration. The deciding question is whether the review represents the form's **current editing session** or an **already captured artifact**.

## Live review: part of the active form workflow

A live `FormReview` reads ordered live field views and reflects what the form would submit at that moment. As the user edits answers, the review updates because its rows are derived from live fields rather than a copied map.

Register it with the form instead of composing it into form children:

```dart
PaginatedForm(
  review: const FormReview(
    heading: 'Release summary',
    fieldSetEditing: true,
    showsSubmissionStatus: true,
    submitLabel: 'Publish release',
    sensitiveLabels: {'signing key'},
  ),
  onSuccess: (values) async {
    return 'Published ${values['version']}';
  },
  fieldSets: const [
    FieldSet(
      name: 'Release',
      children: [
        TextInput(label: 'version', initialValue: '1.4.0'),
        PasswordInput(label: 'signing key'),
      ],
    ),
  ],
)
```

The form owns placement:

- `PaginatedForm` appends the live review as the generated final `Review` step.
- `SingleForm` places it after the user-supplied body.
- `RotatingForm` places it after the active field set's user-supplied body, so it reflects the mounted active workflow.

Forms reject `FormReview` in user-supplied children, including a review hidden inside layout wrappers such as `Column`. That restriction is deliberate: only the form-owned `review` placement can participate correctly in pagination, scrolling, focus, and submit ownership.

A live review can also provide workflow actions:

- `fieldSetEditing` groups answers by field set and adds jump-back edit actions where field-set editing is meaningful.
- `showsSubmissionStatus` lets the review host validation, busy, cancellation, retry, and success feedback.
- `submitLabel` puts the final Submit action inside the review.

Use a live review when the user still needs to inspect or correct current answers before submitting.

## Submit ownership: `submitLabel` and `ownsSubmitAction`

Setting `submitLabel` is the public way to make a live review own submission:

```dart
const FormReview(
  showsSubmissionStatus: true,
  submitLabel: 'Publish release',
)
```

With a non-null `submitLabel`, the review renders its own `FormSubmitAction` after the answer groups and feedback. The enclosing form then suppresses its shell-provided Submit action so the user does not see duplicate submit controls.

`FormReview.ownsSubmitAction` is the derived boolean the form implementations use for that decision:

```dart
bool get ownsSubmitAction => submitLabel != null;
```

Application code normally does not set or inspect `ownsSubmitAction`; configure `submitLabel` instead. It is also unrelated to placing a review in children. `FieldSet(ownsSubmitAction: true)` remains the escape hatch for custom body-owned submit chrome, but it is not needed for a form-registered review step.

## Fixed receipt: an immutable artifact outside the form

`FormReview.fixed` renders values captured earlier. The constructor copies the supplied map into an unmodifiable fixed snapshot:

```dart
final receipt = _submittedReceipt;
if (receipt != null) {
  return FormReview.fixed(
    heading: 'Submitted claim',
    values: receipt,
    sensitiveLabels: const {'card last four'},
  );
}
```

A fixed receipt does not read the enclosing form and does not update when the user later edits. It has no live field views, so live-review behavior such as field-set editing, hosted submission feedback, and a review-hosted Submit action does not apply.

That immutability is the point. When `values` comes from `onSuccess`, the receipt represents exactly what was submitted for that attempt, even if the application keeps the form alive afterwards. The same shared presentation seams remain available: `valueFormatter`, `rowBuilder`, `groupRows`, `groupBuilder`, `emptyMarker`, and `sensitiveLabels`.

Render fixed reviews outside the form as post-submit receipts, persisted submission summaries, or audit snapshots. Passing `FormReview.fixed` to a form's `review` property is rejected because that property is reserved for the live review participating in the current workflow.

## Choosing between them

Use a **live review** when the answer to any of these questions is yes:

- Should the display change as the user edits?
- Should the user jump back from the review to correct answers?
- Should validation or submission feedback appear inside the review?
- Should the final Submit action live inside the review?

Use a **fixed receipt** when the answer to any of these questions is yes:

- Is this a record of a completed submission?
- Should the display remain unchanged after later edits?
- Is the data loaded from application-owned persistence rather than mounted fields?
- Is the form itself no longer the interactive focus of the screen?

If you need live form data outside the form without registering a review, use an external `FormController` and `FormController.snapshot()` instead. That external state can then drive either custom live UI or a fixed post-submit receipt.

## See also

- [How to build a multi-step release checklist with a live review step](/recipes/how-to-build-a-multi-step-release-checklist-with-a-live-review-step/)
- [How to build an expense claim form with live preview and a post-submit receipt](/recipes/how-to-build-an-expense-claim-form-with-live-preview-and-a-post-submit-receipt/)
- [About PaginatedForm](/explanation/forms/paginated-form/)
- [About SingleForm](/explanation/forms/single-form/)
- [About RotatingForm](/explanation/forms/rotating-form/)
