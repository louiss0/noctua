---
title: About LocalDateTimeField
description: The conceptual role of LocalDateTimeField in Noctua.
sidebar:
  label: LocalDateTimeField
  order: 5
---

`LocalDateTimeField` is the segmented civil editing model for a calendar date and wall-clock time combined. It is the widest of the civil editors: year, month, day, hour, and minute segments in one continuous editing flow.

Imagine a release-coordination single form. The user focuses `freeze at`, enters a date and then continues directly into a time, producing a single answer like "June 15, 2026 at 03:00"—as a civil idea, not a zoned instant.

## What it expresses

The answer is a `SegmentedCivilValue<LocalDateTime>`: raw segment state plus a zoneless `LocalDateTime` when every segment is complete and calendar-correct. The `Local` in the name is the semantic commitment: there is no offset, no UTC conversion, and no system-time-zone interpretation. Daylight-saving gaps and overlaps are not this type's problem, because the value never claims to be a real moment.

Partial or impossible input—an empty time segment, a February 30—is preserved in the segments with `value` as `null`. The form never blocks it, because deciding what partial means is application policy.

## How it behaves in a single form

The editor is one focus stop in Tab traversal with the shared segmented vocabulary: digits type into the focused segment and auto-advance through the whole sequence—year into month into day into hour into minute. Left and Right move back and forth across all segments, Up and Down adjust the focused segment within its range, and Backspace erases digits while deliberately permitting partial input.

Because every segment is one continuous flow, the user experiences the answer as one value rather than a date field followed by a time field. F1 identifies the control as `date/time`.

## How its features are accessed

A minimal usage starts blank:

```dart
SingleForm(
  onSubmit: (values) {},
  children: const [
    LocalDateTimeField(label: 'freeze at'),
  ],
)
```

`initialValue` seeds a complete date-time, and `includeSeconds` adds a second segment for fine-grained answers:

```dart
LocalDateTimeField(
  label: 'freeze at',
  initialValue: LocalDateTime(Date(2026, 6, 15), Time(3, 0)),
)
```

```dart
LocalDateTimeField(
  label: 'incident started',
  includeSeconds: true,
)
```

Inside a `SingleForm`, `standaloneFocused` is ignored.

## What Submit emits

Submit emits the segmented answer under the label:

```dart
// If the label is 'freeze at':
final answer = values['freeze at'] as SegmentedCivilValue<LocalDateTime>;
answer.value; // a LocalDateTime when complete, null when partial
```

If the application needs a real instant, it combines this civil value with zone knowledge of its own. The field's responsibility ends at preserving exactly what the user entered.
