---
title: About ColorPaletteInput
description: The conceptual role of ColorPaletteInput in Noctua.
sidebar:
  label: ColorPaletteInput
  order: 2
---

`ColorPaletteInput` is a color input built from curated swatches. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when the application wants users to choose among deliberate colors rather than enter arbitrary notation.

## How to think about it

A palette encodes design intent. Constraint is the point: the application decides which colors belong in the experience.

Color fields balance direct notation with curated choice. They produce application data rather than merely selecting a display color.

## Illustration

```dart
ColorPaletteInput(label: 'theme color', swatches: defaultColorSwatches)
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
