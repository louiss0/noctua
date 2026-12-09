---
title: About ColorTextInput
description: The conceptual role of ColorTextInput in Noctua.
sidebar:
  label: ColorTextInput
  order: 1
---

`ColorTextInput` is a color input driven by typed color notation. Like every Noctua field, it owns its editing state and exposes its current answer without deciding whether that answer is valid for the application.

## Why it exists

Use it when users need expressive color entry such as hex, RGB/RGBA, HSL/HSLA, or named colors. Supported notation can become an RgbColor answer.

## How to think about it

ColorTextInput favors precision and freedom. It is suited to advanced configuration, design tools, and theme authoring.

Color fields balance direct notation with curated choice. They produce application data rather than merely selecting a display color.

## Illustration

```dart
ColorTextInput(label: 'accent color')
```

The example illustrates the component's role rather than its complete API. In a form, the label also becomes the submission key; validation and side effects remain application-owned.
