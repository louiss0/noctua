---
title: How to build an expense claim form with live preview and a post-submit receipt
description: Read live answers outside SingleForm with FormController and render a post-submit receipt with FormReview.fixed.
---

Build a screen that reads live answers outside `SingleForm` via an externally owned `FormController` and transitions to a `FormReview.fixed` receipt screen inside the running TUI after submission.

## Prerequisites

- An existing Nocterm app with `package:noctua/noctua.dart` imported.

## Steps

### 1. Own a `FormController` and subscribe to answer changes

Create a `FormController` in your `State`, register an answer-change listener in `initState`, and remove it in `dispose`. Read a fresh live snapshot with `_controller.snapshot()` whenever an answer changes:

```dart
class _ExpenseClaimAppState extends State<ExpenseClaimApp> {
  final FormController _controller = FormController();
  Map<String, Object?> _liveSnapshot = const {};
  Map<String, Object?>? _submittedReceipt;

  @override
  void initState() {
    super.initState();
    _controller.addAnswerChangeListener(_handleAnswerChange);
  }

  @override
  void dispose() {
    _controller.removeAnswerChangeListener(_handleAnswerChange);
    super.dispose();
  }

  void _handleAnswerChange(FormAnswerChange _) {
    setState(() {
      _liveSnapshot = _controller.snapshot();
    });
  }
```

### 2. Render the live preview alongside `SingleForm` and swap to `FormReview.fixed` on submit

Pass `controller: _controller` to `SingleForm`. Inside `onSuccess`, store the fixed submission map and return `null` so the form does not show inline success chrome before transitioning to `FormReview.fixed`:

```dart
  @override
  Component build(BuildContext context) {
    final receipt = _submittedReceipt;
    if (receipt != null) {
      return FormReview.fixed(
        heading: 'Submitted claim',
        values: receipt,
        sensitiveLabels: const {'card last four'},
      );
    }

    final merchant = (_liveSnapshot['merchant'] as String?) ?? '';
    final amount = _liveSnapshot['amount'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Live preview: ${merchant.isEmpty ? '(unnamed)' : merchant} — \$${amount ?? 0}',
        ),
        const SizedBox(height: 1),
        Expanded(
          child: SingleForm(
            controller: _controller,
            submitLabel: 'Submit claim',
            onSuccess: (values) {
              setState(() {
                _submittedReceipt = values;
              });
              return null;
            },
            children: const [
              TextInput(label: 'merchant'),
              DecimalInput(label: 'amount'),
              TextInput(label: 'card last four', initialValue: '4242'),
            ],
          ),
        ),
      ],
    );
  }
}
```

## Adapting to your app

- **Paginated forms**: `FormController.snapshot()` includes fields from every field set in registration order, including inactive ones.
- **Rotating forms**: Because inactive field sets are unmounted in `RotatingForm`, `FormController.snapshot()` contains only the active field set's fields.
- **Receipt presentation**: `FormReview.fixed` defaults to canonical JSON; pass `presentation: FormReviewPresentation.attrs` for static key-and-value rows. Both presentations read the captured map without mutating it.

## See also

- [Live reviews and fixed receipts](/explanation/forms/live-reviews-and-fixed-receipts/)
- [About SingleForm](/explanation/forms/single-form/)
- [About DecimalInput](/explanation/fields/numeric/decimal-input/)
- Verified interaction test in the repository: `test/recipes/expense_claim_controller_receipt_test.dart`
