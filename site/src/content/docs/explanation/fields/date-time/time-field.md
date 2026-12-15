---
title: About TimeField
description: The conceptual role of TimeField in Noctua.
sidebar:
  label: TimeField
  order: 4
---

![TimeField example](/assets/fields/time-field.png)

`TimeField` is the segmented civil editing model for a time of day. It answers questions like "when should the backup run" with a wall-clock time, deliberately unconnected to any date or time zone.

Imagine an operations single form. The user focuses `backup time`, types `02` for the hour and `30` for the minute, and submits. The answer means two-thirty in the morning as a civil idea; converting it into a real moment is the application's job.

## What it expresses

While editing, the field state is a `SegmentedCivilValue<Time>`: raw segment state plus a zoneless `Time` when the segments are complete and correct. Hour, minute, and optional second segments each clamp to their own ranges, while partial input is preserved with `value` as `null` inside the segmented state.

The ordinary submission value is only the parsed `Time?`. Blank or incomplete input therefore emits `null` rather than a malformed string or a segmented wrapper. The zoneless nature matters: 02:30 does not exist twice or zero times here, because there is no daylight-saving interpretation at all. The civil time is exactly what the user typed, and the application decides later how it maps onto real moments.

## How it behaves in a single form

The editor is one focus stop in Tab traversal with the shared segmented vocabulary: digits type into the focused segment and auto-advance at fixed width, Left and Right move between segments, Up and Down adjust the focused segment clamped to its range, and Backspace erases digits while deliberately permitting partial input.

F1 identifies the control as `time` and lists the segment keys.

## How its features are accessed

A minimal usage starts blank with hour and minute segments:

```dart
SingleForm(
  onSuccess: (values) => null,
  children: const [
    TimeField(label: 'backup time'),
  ],
)
```

`initialValue` seeds a complete time, and `includeSeconds` adds a third segment when second precision matters:

```dart
TimeField(
  label: 'backup time',
  initialValue: Time(2, 30),
)
```

```dart
TimeField(
  label: 'maintenance start',
  initialValue: Time(23, 59, 30),
  includeSeconds: true,
)
```

Inside a `SingleForm`, `standaloneFocused` is ignored.

## What Submit emits

Submit emits the parsed time or `null` under the label:

```dart
// If the label is 'backup time':
final answer = values['backup time'] as Time?;
// Time(2, 30) when complete, null when blank or partial
```

The application interprets the civil time—attaching it to a date, a zone, a schedule—after receiving the parsed value. The raw segment strings remain part of the field's inspectable editing state rather than polluting the ordinary submission map.
