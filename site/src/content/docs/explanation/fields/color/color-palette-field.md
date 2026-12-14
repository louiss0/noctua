---
title: About ColorPaletteField
description: The conceptual role of ColorPaletteField in Noctua.
sidebar:
  label: ColorPaletteField
  order: 2
---

![ColorPaletteField example](/assets/fields/color-palette-field.png)

`ColorPaletteField` is the curated-choice color editing model. Instead of asking the user to write notation, the application offers a closed grid of swatches and the answer is a typed `RgbColor` chosen from that set.

Imagine a status-dashboard single form. The user focuses `status color` and moves through a small grid—ok, warn, error, info—selecting one. The application never receives novel colors, because the palette is the world of the answer, just as a choice field's options are the world of its answer.

## What it expresses

The answer is a typed `RgbColor`—immutable red, green, blue channels with optional alpha—or `null` before anything is selected. `RgbColor` is independent of the terminal's UI color type, so the answer is plain application data with a canonical hex serialization.

Every color cell pairs its swatch with a readable name, canonical hex, and numeric channels. Color is never the sole carrier of meaning, because terminals, themes, and eyes all differ.

## How it behaves in a single form

The palette is one focus stop in Tab traversal. Arrow keys move through the swatch grid—Left and Right along rows, Up and Down by the column stride. Enter or Space selects the highlighted swatch and commits its typed color. Movement alone does not select; selection is a deliberate activation.

F1 identifies the control as `color palette` and lists the navigation keys.

## How its features are accessed

A minimal usage uses the small terminal-safe default palette:

```dart
SingleForm(
  onSuccess: (values) => null,
  children: const [
    ColorPaletteField(label: 'brand color'),
  ],
)
```

`initialValue` pre-selects a typed color:

```dart
ColorPaletteField(
  label: 'brand color',
  initialValue: RgbColor(102, 51, 153),
)
```

`swatches` supplies the curated choices in display order, `columns` sets the grid shape and the Up/Down stride, and `width` divides terminal space across columns:

```dart
ColorPaletteField(
  label: 'status color',
  swatches: [
    ColorSwatch('ok', RgbColor(0, 160, 80)),
    ColorSwatch('warn', RgbColor(220, 160, 0)),
    ColorSwatch('error', RgbColor(210, 50, 50)),
    ColorSwatch('info', RgbColor(40, 120, 220)),
  ],
  columns: 2,
  width: 40,
)
```

Inside a `SingleForm`, `standaloneFocused` is ignored.

## What Submit emits

Submit emits the selected `RgbColor`, or `null` when nothing is selected:

```dart
// If the label is 'status color':
final answer = values['status color'] as RgbColor?;
answer?.toHex(); // canonical '#rrggbb' serialization
```

The pair of color fields mirrors the wider design: `ColorInput` preserves what the user wrote; `ColorPaletteField` commits what the user chose from a closed set.
