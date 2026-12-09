---
title: About RotatingForm
description: The runtime workflow of independent named form bodies.
---

`RotatingForm` is the most conceptually specific of Noctua's three form containers. It presents multiple named bodies in the same shell, exactly one at a time, but those bodies are not steps in one larger form. They are independent workflows sharing screen space and navigation chrome.

That independence explains the behavior that most distinguishes the rotating form: switching is destructive. When the user commits a switch, the outgoing body is unmounted and its field state is discarded. Returning later recreates that body from its initial configuration.

## The rotation workflow

### 1. One field set mounts first

The rotating form validates its fixed sequence, selects `initialIndex`, and mounts only that active field set. Its fields register with the controller, and the first field receives focus when registration completes. The other named field sets are represented in the rotation controls but are not mounted as editing state.

### 2. The user works in the active body

Editing behaves like a small self-contained form. The focused field owns its answer, Tab and Shift+Tab traverse the active body's fields and actions, and Submit would emit only this active body's values.

The inactive names are contexts the user can move to; they are not hidden steps retaining answers.

### 3. Rotation can be explored before it is committed

The name strip is one composite focus stop. Arrow keys move a highlight across names without switching the active body. Enter or Space commits the highlighted name. Escape or focus loss reverts an uncommitted highlight.

This two-stage interaction prevents destructive context switching from happening merely because the user browsed the available names. Clicking a name, or activating Previous or Next, commits a switch directly when rotation is enabled.

### 4. A committed switch remounts the body

When a switch is committed, the outgoing field set is unmounted. Its field components unregister and their editing state is discarded. The incoming field set is then mounted from its configuration, its initial values seed new field state, and focus moves to its first field.

The form reports the committed transition through `onFormChanged`. There is no imperative application API for rotating; after mount, rotation is user-controlled unless the form is configured with rotation disabled.

### 5. Submit belongs to whichever body is active

Submit reads the currently mounted active body and emits a `RotatingFormSubmission` containing the active field set's name, index, and fixed label-keyed values. Because inactive bodies are unmounted, they contribute nothing to the snapshot.

Returning to a previous name does not restore the old attempt. It starts that named workflow again from its initial state.

## The name strip expresses identity, not progress

A rotating form displays the names of its bodies in a horizontal name strip. The strip resembles a tab selector more than a wizard progress indicator. It does not say that the user is on step two of five, and it does not imply that later names are locked until earlier names are complete.

The user can highlight names without committing to them. Enter or Space commits the highlighted name; Escape or focus loss reverts an uncommitted highlight. That distinction matters because browsing available contexts should not destroy the current context by accident.

Previous and Next actions can rotate through the same sequence, but even there the motion is selection among independent bodies rather than advancement through a task.

## A rotating submission is scoped

Unlike `SingleForm` and `PaginatedForm`, a rotating form does not emit a plain map alone. It emits a `RotatingFormSubmission` containing the active field set's name, index, and label-keyed values.

That extra identity is essential. Two independent workflows can contain the same labels because they are not aggregated into one shared namespace. The consuming application needs to know which workflow produced the map before it can interpret the values.

## Field sets are reusable configuration, not shared meaning

Paginated and rotating forms both use `FieldSet` objects. The shared type is a convenience for configuration: children, name, width, layout, structure, submit labeling, and body color emphasis can be expressed once.

The meaning still comes from the container. The same `FieldSet` configuration is a retained step when placed in a paginated form and an independent disposable body when placed in a rotating form. This is a deliberate separation of configuration from semantics.

## When rotation is the right model

Rotation fits situations such as a settings hub, operations console, or command workspace where several compact workflows are peers. The user chooses the kind of work first, completes that active workflow, and submits it as a unit.

It is a poor fit for checkout, onboarding, setup wizards, or any process whose final result depends on answers collected across stages. Those tasks need retained state and one aggregate submission, which is exactly what `PaginatedForm` provides.

The shortest test is this: if switching away should feel like leaving one task to do another, rotation is appropriate. If it should feel like going backward or forward inside the same task, it is not.
