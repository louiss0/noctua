# Form-owned submission pipelines

Status: accepted

## Context

Forms previously emitted a fixed snapshot through a raw `onSubmit` callback, and consumers wrapped a form in the public `SubmissionWorkflow` component (backed by `SubmissionWorkflowController`) to get validation, progress, error recovery, and success screens. The wrapper had to be composed around every form through a builder that threaded `submit`, a form controller, and a busy flag back into the form. Validation was a typed transformation (`ValidationSuccess<T>(value)`) whose output fed a separate `operation`, and success and status presentation went through separate builder seams.

That split put submission coordination outside the forms that own the Submit action, the field state, the focus model, the paginated reveal behavior, and the rotating lock. Each consumer re-assembled the same plumbing, and the forms could not place feedback relative to their own Submit actions or reviews.

## Decision

Each form instance owns exactly one internal submission pipeline. The pipeline is shared by `SingleForm`, `PaginatedForm`, and `RotatingForm` and is not exported as a public controller.

- `SubmissionWorkflow`, `SubmissionWorkflowController`, their state snapshot types, the workflow status/success builders, and raw `onSubmit` callbacks are removed with no compatibility aliases.
- Forms accept an optional `validate`, a required `onSuccess`, an optional `feedbackValidator`, an optional `onCancel`, and `validatingMessage`/`processingMessage` (defaults `Validating submission...` and `Processing submission...`).
- Submit captures one fixed submission. `validate` returns a non-generic `ValidationResult` verdict over that submission; it never transforms it. `onSuccess` receives the same submission object and may return a success message. Null or blank messages produce no success chrome.
- Validation and success callbacks may be synchronous or asynchronous. Answers stay editable while work is pending; duplicate Submit activations are ignored while busy.
- A validation failure returns to editing and enables reactive correction feedback that never calls `onSuccess`. A validation exception is an operational error without retry. A success-work exception is retryable with the same submission until answers change.
- Cancellation logically invalidates in-flight work and calls the optional hook; arbitrary futures are not force-stopped. Generation checks discard stale validation, feedback, and success completions.
- `PaginatedForm` validates only on final Submit and submits every field set, including unvisited defaults; Back and Next never validate. `RotatingForm` submits a `RotatingFormSubmission`, locks committed rotation while busy, and discards field-set-scoped feedback on destructive switches.
- Feedback appears near the shell-provided Submit action, unless a live review (`FormReview` or `PaginatedFormReview`) sets `showsSubmissionStatus`, in which case it appears after the review's answer content and before a review-hosted Submit action. At most one live review per form may opt in; fixed reviews never host feedback.

Validation rules and side effects remain application-owned. Noctua stays independent of any validation library.

## Considered options

- **Keep `SubmissionWorkflow` as an optional wrapper beside form-owned pipelines**: rejected because two parallel submission models would diverge and keep the builder plumbing alive.
- **Keep typed validation transformations**: rejected because a verdict over the fixed submission is enough for feedback, and passing the same submission to `onSuccess` removes the separate `operation` stage.
- **Validate on paginated Next/Back or per step**: rejected; validation is a submission-time verdict.
- **Expose the pipeline as a public controller**: rejected because it would recreate the removed workflow controller.
- **Lock all editing during async work**: rejected; only rotating field-set switches are locked.

## Consequences

- This is a hard-breaking API change for every form consumer: `onSubmit` becomes `onSuccess`, and workflow wrappers are replaced by form parameters.
- Validation results lose their type parameter; `ValidationSuccess` carries no value.
- Success screens move to application code reacting inside `onSuccess`, or to the returned success message.
- Timeout policies, retry backoff, parallel submissions, persistent job recovery, and cross-field-set rotating aggregation remain out of scope.
