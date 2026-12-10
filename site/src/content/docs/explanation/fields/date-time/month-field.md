---
title: About MonthField
description: The conceptual role of MonthField in Noctua.
sidebar:
  label: MonthField
  order: 2
---

`MonthField` is the segmented civil editing model for a calendar year-and-month. It exists for questions whose granularity is a month—billing periods, reporting windows, sprints-at-scale—where a day component would be noise.

Imagine a finance single form. The user focuses `billing month`, types `2026` for the year and `12` for the month, and submits. The control never asks which day, because the question itself is month-shaped.

## What it expresses

The answer is a `SegmentedCivilValue<Month>`: raw segment state plus a zoneless `Month` when both segments are complete and calendar-correct. The month segment is constrained to 1 through 12 by its own range, but partial input—such as a year with no month—is preserved faithfully with `value` as `null` inside the segmented answer.

`Month` is a civil value: it identifies a cell on the calendar, not a span of moments in any time zone. Whether a month is open, closed, or billable is application policy.

## How it behaves in a single form

The editor is one focus stop in Tab traversal and shares the segmented key vocabulary of all civil editors: digits type into the focused segment and auto-advance at fixed width, Left and Right move between the year and month segments, Up and Down adjust the focused segment within its range, and Backspace erases digits—deliberately allowing partial input.

Adjusting the month segment with arrow keys clamps at 1 and 12 rather than rolling into adjacent years; crossing year boundaries is the user's explicit editing choice, not an accident of arithmetic. F1 identifies the control as `month`.

## How its features are accessed

A minimal usage starts blank:

```dart
SingleForm(
  onSubmit: (values) {},
  children: const [
    MonthField(label: 'billing month'),
  ],
)
```

`initialValue` seeds a complete year-and-month:

```dart
MonthField(
  label: 'billing month',
  initialValue: Month(2026, 12),
)
```

Inside a `SingleForm`, `standaloneFocused` is ignored.

## What Submit emits

Submit emits the segmented answer under the label:

```dart
// If the label is 'billing month':
final answer = values['billing month'] as SegmentedCivilValue<Month>;
answer.value; // Month(2026, 12) when complete, null when partial
```

The application decides whether partial input is an unfinished answer to reject or a meaningful state in itself; the field's job is to preserve the distinction.
