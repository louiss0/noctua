---
title: About DateField
description: The conceptual role of DateField in Noctua.
sidebar:
  label: DateField
  order: 1
---

![DateField example](/assets/fields/date-field.png)

`DateField` is the segmented civil editing model for a calendar date. Instead of parsing free text, the editor is built from fixed-width segments—year, month, and day—that the user fills in piece by piece.

Imagine a project-planning single form. The user focuses `start date`, types `2026` and auto-advances into the month segment, types `06`, then `15`. Each segment has its own width and range, so the structure of a date is edited rather than typed as a flat string.

## What it expresses

The answer is a `SegmentedCivilValue<Date>`: the raw segment state plus a zoneless `Date` when every segment is complete and calendar-correct. The raw segments are always preserved, so partial input like a filled year with an empty day, or impossible input like February 30, is emitted faithfully rather than rejected. In those cases `value` is `null` inside the segmented answer.

`Date` is a civil value: no time zone, no UTC conversion, no daylight-saving semantics. It is a calendar position, not a moment. Validation of what the date means—past, future, blackout periods—belongs to the application.

## How it behaves in a single form

The editor is one focus stop in Tab traversal. Digits type into the focused segment and auto-advance when the segment reaches its fixed width; typing in a full segment starts it over. Left and Right move between segments. Up and Down increment or decrement the focused segment, clamped to that segment's own range. Backspace erases digits within the segment, deliberately creating partial input, and moves to the previous segment when the current one is empty.

F1 identifies the control as `date` and lists the segment keys, so the editing model is discoverable in the running form.

## How its features are accessed

A minimal usage starts blank:

```dart
SingleForm(
  onSuccess: (values) => null,
  children: const [
    DateField(label: 'start date'),
  ],
)
```

`initialValue` seeds a complete date, which the segments display and the user can edit:

```dart
DateField(
  label: 'start date',
  initialValue: Date(2026, 6, 15),
)
```

Inside a `SingleForm`, `standaloneFocused` is ignored.

## What Submit emits

Submit emits the segmented answer under the label:

```dart
// If the label is 'start date':
final answer = values['start date'] as SegmentedCivilValue<Date>;
answer.value; // Date(2026, 6, 15) when complete, null when partial
answer.segments; // the raw segment strings, always preserved
```

The form never blocks blank, incomplete, or impossible input. The application reads both the raw segments and the parsed value and decides what each state means.
