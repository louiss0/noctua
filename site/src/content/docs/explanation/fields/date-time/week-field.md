---
title: About WeekField
description: The conceptual role of WeekField in Noctua.
sidebar:
  label: WeekField
  order: 3
---

`WeekField` is the segmented civil editing model for an ISO-style week of a year. It exists for planning questions whose natural unit is the week—sprints, rotations, shipping windows—where neither a single date nor a whole month matches the shape of the answer.

Imagine an engineering-planning single form. The user focuses `sprint week`, types the year, then a two-digit week number. The answer names a week, not a day, because the team plans in weeks.

## What it expresses

The answer is a `SegmentedCivilValue<Week>`: raw segment state plus a zoneless `Week` when both segments are complete and correct for the calendar. Week numbers have their own range, and input outside the possible weeks of a year parses to `null` inside the segmented answer while the raw digits remain visible and emitted.

Like all civil types in Noctua, `Week` is zoneless: it is a calendar label, not an interval of moments. Which week is the current one, or whether a week is open for planning, is application knowledge.

## How it behaves in a single form

The editor is one focus stop in Tab traversal with the shared segmented vocabulary: digits type into the focused segment and auto-advance at fixed width, Left and Right move between the year and week segments, Up and Down adjust the focused segment within its range, and Backspace erases digits while deliberately permitting partial input.

F1 identifies the control as `week` and lists the segment keys, so users discover the editing model without leaving the form.

## How its features are accessed

A minimal usage starts blank:

```dart
SingleForm(
  onSubmit: (values) {},
  children: const [
    WeekField(label: 'sprint week'),
  ],
)
```

`initialValue` seeds a complete year-and-week:

```dart
WeekField(
  label: 'sprint week',
  initialValue: Week(2026, 48),
)
```

Inside a `SingleForm`, `standaloneFocused` is ignored.

## What Submit emits

Submit emits the segmented answer under the label:

```dart
// If the label is 'sprint week':
final answer = values['sprint week'] as SegmentedCivilValue<Week>;
answer.value; // Week(2026, 48) when complete and valid, otherwise null
```

The raw segments always arrive with the parsed result, so application validation can distinguish "no answer yet" from "an impossible week the user actually typed."
