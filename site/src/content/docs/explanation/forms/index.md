---
title: Why forms exist
description: The design ideas behind Noctua's three form containers.
---

A terminal field is useful by itself, but real input rarely consists of one isolated answer. A form exists because a group of answers has a shape: the answers belong together, they are traversed together, and at some point the user commits them together.

Noctua treats that shape as a design decision rather than a visual container. It separates three concerns that form systems often merge:

1. **A field owns its answer.** Editing state, partial input, focus, and control-specific keyboard behavior live inside the field.
2. **A form owns composition and navigation.** It arranges fields, moves focus, decides what structural movement means, and materializes a submission.
3. **The application owns judgment.** Validation, persistence, network access, error recovery, and success behavior happen outside the form.

That separation explains most of Noctua's design. It also explains what forms do not do. They do not inspect answers for correctness, reject malformed input, or transform input into domain objects. Those decisions belong to the consuming application.

## The label is the contract

Every field has a label. In a form, that label is more than visible text: it identifies the field and becomes the key in the submitted map. Because labels are keys, they must be unique within the form that aggregates them.

When Submit is activated, the form reads current answers and emits a fixed map. Later edits do not mutate that map. The application receives a stable artifact instead of a live view into component state.

## Navigation is part of meaning

The three form containers differ less in what they render than in what movement means.

- `SingleForm` puts every field in one continuous body. Movement is ordinary focus traversal; there is no structural journey.
- `PaginatedForm` creates a fixed sequence. Moving backward and forward changes which part of one larger form is visible, but it does not erase earlier answers.
- `RotatingForm` creates independent named bodies. Switching is a change of context, not progress through a sequence, and it deliberately discards the outgoing body's state.

These distinctions matter because similar visuals can imply different promises. A Back button in a sequence implies that earlier work still exists. A name in a rotating selector implies a separate kind of work. Noctua makes that difference explicit rather than leaving it as a styling accident.

## Reading the behavior captures

The single, paginated, and rotating form explanations each begin with a short looping capture. Read those captures as behavioral evidence, not as demonstrations of color or decoration.

- In the [SingleForm capture](/explanation/forms/single-form/), watch the fields while focus moves. They share one continuous editing session; if the body overflows, focus-following scroll keeps the focused answer visible instead of ending that continuity.
- In the [PaginatedForm capture](/explanation/forms/paginated-form/), watch the typed display name. The user moves forward and then back; the answer is still present because inactive field sets remain mounted.
- In the [RotatingForm capture](/explanation/forms/rotating-form/), watch the typed profile input. The user switches away and then returns; the body has been recreated from its initial configuration because rotation is destructive.

The important contrast is not the motion itself. All three interfaces involve movement. The contrast is what that movement promises about the user's work: shared continuity in a single form, preservation in pagination, and disposal in rotation.

The captures use realistic presentation scenarios and distinct dark certified ambient color themes so each terminal is legible. Their colors are presentation choices, not the behavioral lesson.

## Forms do not validate

Noctua's forms emit answers; they do not decide whether those answers are good. This is not missing functionality. It is the boundary that keeps the form reusable.

A blank string, malformed email address, impossible date, missing selection, or unusable file path may be invalid in one application and meaningful intermediate input in another. The field preserves what the user actually did. The form faithfully aggregates it. Validation interprets the result afterward, in the application that understands the domain.

Each form owns a submission pipeline at that boundary. It captures the fixed submission, asks the application's `validate` callback for a verdict, and hands the same submission to the application's `onSuccess` callback. The form coordinates progress, feedback, retry, and cancellation; the rules and side effects stay in the application.

## Choosing the form

Choose `SingleForm` when the whole input task fits in one continuous reading and editing context. Choose `PaginatedForm` when a single task is easier to understand as ordered stages and earlier answers must remain intact. Choose `RotatingForm` when the user is switching between independent named workflows rather than completing one larger workflow in steps.

The important question is not “which form looks better?” It is “what promise should navigation make?”
