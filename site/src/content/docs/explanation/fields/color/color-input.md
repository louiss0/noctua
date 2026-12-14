---
title: About ColorInput
description: The conceptual role of ColorInput in Noctua.
sidebar:
  label: ColorInput
  order: 1
---

![ColorInput example](/assets/fields/color-input.png)

`ColorInput` is the structural color-notation editing model. It emits a typed `RgbColor` when the visible input is complete, or `null` while blank or incomplete.

## What it expresses

The notation grammar is explicit through `mode`: fixed six- or eight-digit hexadecimal, RGB channels, or HSL channels. Hex shorthand, named colors, and hidden union parsing are not part of the editing contract. Input that cannot fit the selected grammar is rejected atomically rather than filtered or rewritten.

## How its features are accessed

```dart
SingleForm(
  onSuccess: (values) => null,
  children: const [
    ColorInput(label: 'accent color'),
  ],
)
```

Use `mode` to choose a channel grammar and `initialValue` to seed a typed color:

```dart
ColorInput(
  label: 'accent color',
  mode: ColorInputMode.rgb,
  initialValue: RgbColor(102, 51, 153),
)
```

## What Submit emits

Submit emits an `RgbColor` or `null` under the label:

```dart
final color = values['accent color'] as RgbColor?;
```

If the application wants a closed designed choice rather than notation entry, use `ColorPaletteField`.
