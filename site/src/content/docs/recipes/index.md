---
title: Recipes
description: Goal-oriented how-to guides for building terminal form applications with Noctua.
---

Goal-oriented how-to guides for building terminal form applications with Noctua. Each guide walks through a concrete mini-app problem using `SingleForm`, `PaginatedForm`, or `RotatingForm` and is backed by an interaction test under `test/recipes/`.

## Validation and submission pipeline

- [How to build a server connection form with reactive validation](/recipes/how-to-build-a-server-connection-form-with-reactive-validation/) — validate a `SingleForm` submission, jump from validation issues to fields, and update reactive validation feedback as the user edits.
- [How to build a database migration runner with async submission, cancellation, and retry](/recipes/how-to-build-a-database-migration-runner-with-async-submission-cancellation-and-retry/) — run asynchronous validation and success work, customize busy messages, cancel pending work, and retry operational errors.
- [How to build a package manifest wizard validated with Zema](/recipes/how-to-build-a-package-manifest-wizard-validated-with-zema/) — connect an external schema validator (`zema`) to a `PaginatedForm` submission pipeline and reveal offending fields across field sets.

## Multi-step and rotating forms

- [How to build a multi-step release checklist with a live review step](/recipes/how-to-build-a-multi-step-release-checklist-with-a-live-review-step/) — register a `PaginatedFormReview` that becomes the final step and groups attrs answers by field set, masks sensitive values, supports row-level and group-level edit jumps, and hosts Submit.
- [How to build an incident command console with a rotating form](/recipes/how-to-build-an-incident-command-console-with-a-rotating-form/) — switch between independent workflows with `RotatingForm`, handle `RotatingFormSubmission`, and apply per-field-set overrides.

## Help, navigation, layout, and external state

- [How to build a keyboard-first cluster provisioning form with generated help](/recipes/how-to-build-a-keyboard-first-cluster-provisioning-form-with-generated-help/) — customize `navigationChord`, Vim navigation aliases, and constructor-level field `explanation` values for generated help.
- [How to build a long-form audit intake with automatic overflow scrolling](/recipes/how-to-build-a-long-form-audit-intake-with-automatic-overflow-scrolling/) — arrange a tall `SingleForm` with `FormLayout` and `FormNote` so the scrollable body region follows focus while Submit stays pinned.
- [How to build an expense claim form with live preview and a post-submit receipt](/recipes/how-to-build-an-expense-claim-form-with-live-preview-and-a-post-submit-receipt/) — read live answers outside the form with `FormController` and render a post-submit receipt with `FormReview.fixed`.

## Theming and ASCII presentation

- [How to build a legacy-terminal diagnostics form in strict ASCII](/recipes/how-to-build-a-legacy-terminal-diagnostics-form-in-strict-ascii/) — compose an `AsciiThemeProfile` with an ASCII skin, component treatments, a shell treatment, and a nested `AsciiThemeScope` override.
- [How to build a themed workspace switcher with per-workflow color and layout overrides](/recipes/how-to-build-a-themed-workspace-switcher-with-per-workflow-color-and-layout-overrides/) — combine a certified ambient color theme with per-field-set body themes, structural themes, width states, and form layouts.
