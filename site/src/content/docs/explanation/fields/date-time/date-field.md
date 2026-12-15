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

While editing, the field state is a `SegmentedCivilValue<Date>`: the raw segment state plus a zoneless `Date` when every segment is complete and calendar-correct. The raw segments are preserved in that editing state, so partial input like a filled year with an empty day is not silently rewritten; its `value` is `null`. Impossible calendar combinations such as February 30 are rejected atomically when editing would create them.

The ordinary submission value is only the parsed `Date?`. Blank or incomplete input therefore emits `null` rather than a malformed string or a segmented wrapper, while calendar-impossible input is prevented by the editor. `Date` is a civil value: no time zone, no UTC conversion, no daylight-saving semantics. It is a calendar position, not a moment. Validation of what the date means—past, future, blackout periods—belongs to the application.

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

Submit emits the parsed date or `null` under the label:

```dart
// If the label is 'start date':
final answer = values['start date'] as Date?;
// Date(2026, 6, 15) when complete, null when blank or partial
```

The form never blocks blank or incomplete input. It emits `null` for those states, and the application decides whether `null` is acceptable. The raw segment strings remain part of the field's inspectable editing state rather than polluting the ordinary submission map.
