---
title: Live reviews and fixed receipts
description: Understand when to register a live FormReview with a form and when to render FormReview.fixed outside the form.
---

Reviews are type-separated by container and presentation is a closed, explicit choice.

- `FormReview` is the ordinary review type for single forms, rotating forms, fixed receipts, and standalone live use. Its `FormReviewPresentation` enum has `json` (the default) and `attrs`.
- `PaginatedFormReview` is the live review type for `PaginatedForm` only. It is not a subtype of `FormReview`, has no fixed factory, and its `PaginatedFormReviewPresentation` enum has `json` (the default), `attrs`, and `editable`.

`FormReview` has two modes with different ownership contracts:

| Mode | Construction | Data source | Correct placement | Purpose |
| --- | --- | --- | --- | --- |
| Live review | `FormReview(...)` or `PaginatedFormReview(...)` | Live fields visible through the enclosing form scope or an explicit controller | Register with the form's `review` property | Let the user inspect, correct, and submit current answers |
| Fixed receipt | `FormReview.fixed(values: ...)` | An immutable map captured earlier | Render outside the form, wherever the host chooses | Show a receipt, audit snapshot, or previously submitted result |

Choosing the wrong mode creates either stale editing UI or an invalid form configuration. The deciding question is whether the review represents the form's **current editing session** or an **already captured artifact**.

## Presentations

**JSON review presentation** is the default everywhere. It renders one valid, indented multiline JSON object in submission-map order. Nulls, empty strings, empty arrays, empty objects, `false`, and `0` keep their exact JSON meanings. Sensitive nonempty answers render as the configured or skin-supplied mask string, while empty sensitive answers keep their exact empty representation. Date/time values use ISO-8601 text, colors use canonical lowercase hex, file paths use their exact path text, and unsupported custom objects use deterministic string conversion. Values without a faithful representation, such as non-finite numbers, circular structures, or maps with non-string keys, throw an encoding error instead of flattening silently.

**Attrs review presentation** renders static, human-readable key-and-value rows. Wide layouts align `key = value` rows across the whole review; narrow layouts switch to compact `key=value` rows. Keys and values quote when needed, rows wrap as one logical row, and lists and maps use compact deterministic shapes quoted as whole values when whitespace requires it. Alignment and wrapping measure terminal cells, including wide Unicode text. Static attrs never makes rows focusable or actionable.

**Editable review presentation** exists only on `PaginatedFormReview`. It renders attrs rows grouped under field-set headings as an interactive correction list. Every row is focusable: Up and Down move by logical row and wrap across all groups, Enter or Space jumps back to the row's source field, and each group has an `Edit` action after its rows that jumps back to that field set. Focused rows use the existing bold primary action focus treatment, and scrolling reuses the paginated overflowing-body region and focus-following scroll.

Changing presentation never changes the submission map, field-state ownership, validation verdicts, or submission pipeline behavior. There is no end-user runtime presentation toggle.

## Live review: part of the active form workflow

A live review reads ordered live field views and reflects what the form would submit at that moment. As the user edits answers, the review updates because it is derived from live fields rather than a copied map.

Register it with the form instead of composing it into form children:

```dart
PaginatedForm(
  review: const PaginatedFormReview(
    heading: 'Release summary',
    presentation: PaginatedFormReviewPresentation.editable,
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

- `PaginatedForm` appends `PaginatedFormReview` as the generated final `Review` step.
- `SingleForm` places `FormReview` after the user-supplied body.
- `RotatingForm` places `FormReview` after the active field set's user-supplied body, so it reflects the mounted active workflow.

Forms reject review components in user-supplied children, including a review hidden inside layout wrappers such as `Column`. That restriction is deliberate: only the form-owned `review` placement can participate correctly in pagination, scrolling, focus, and submit ownership.

A live review can also provide workflow actions:

- `PaginatedFormReviewPresentation.editable` groups answers by field set and adds focusable correction rows plus jump-back edit actions.
- `showsSubmissionStatus` lets the review host validation, busy, cancellation, retry, and success feedback.
- `submitLabel` puts the final Submit action inside the review.
- `editLabel` customizes the visible per-group Edit action in editable presentation; static JSON and attrs render no Edit actions.

Use a live review when the user still needs to inspect or correct current answers before submitting.

## Submit ownership: `submitLabel` and `ownsSubmitAction`

Setting `submitLabel` is the public way to make a live review own submission:

```dart
const FormReview(
  showsSubmissionStatus: true,
  submitLabel: 'Publish release',
)
```

With a non-null `submitLabel`, the review renders its own `FormSubmitAction` after the answer content and feedback. The enclosing form then suppresses its shell-provided Submit action so the user does not see duplicate submit controls.

Both review types expose the derived `ownsSubmitAction` boolean the form implementations use for that decision:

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

A fixed receipt does not read the enclosing form and does not update when the user later edits. It has no live field views, so live-review behavior such as editable correction, hosted submission feedback, and a review-hosted Submit action does not apply. Its `presentation` may still be `FormReviewPresentation.json` (default) or `FormReviewPresentation.attrs`, and `sensitiveLabels`, `maskedValue`, `heading`, and `contextLabel` remain available.

That immutability is the point. When `values` comes from `onSuccess`, the receipt represents exactly what was submitted for that attempt, even if the application keeps the form alive afterwards. Row builders, value formatters, grouping callbacks, empty markers, and field display-formatting hooks are removed.

Render fixed reviews outside the form as post-submit receipts, persisted submission summaries, or audit snapshots. Passing `FormReview.fixed` to a single or rotating form's `review` property is rejected because that property is reserved for the live review participating in the current workflow; `PaginatedForm.review` accepts only the live `PaginatedFormReview` type.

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
