---
title: About ColorTextInput
description: The conceptual role of ColorTextInput in Noctua.
sidebar:
  label: ColorTextInput
  order: 1
---

`ColorTextInput` is the free-notation color editing model. The user writes a color in whatever notation they know—hex, rgb, hsl, or a named color—and the field shows a live preview while preserving the exact text as the answer.

Imagine a theme-configuration single form. The user focuses `accent color`, types `rebeccapurple`, and sees a preview swatch with canonical hex and numeric channels beside the editor. The preview interprets; the answer does not.

## What it expresses

The answer is the exact current `String`, including unfinished or malformed notation. This is the crucial contract: parsing exists to power the preview, never to rewrite or gate the answer. `#663399`, `rebeccapurple`, and a half-typed `rgb(102, 51` are all preserved verbatim, and empty text submits as `''`.

The design keeps interpretation visible but non-destructive. When the text parses, the preview always pairs the swatch with canonical text and numeric channels, because a terminal color alone is not accessible information. When it does not parse, nothing is rejected—the application receives the text and validates it with full knowledge of its own color pipeline.

## How it behaves in a single form

The field is one focus stop in Tab traversal. Printable keys insert text, Backspace deletes it, and Ctrl+U clears the color text. Plain Enter is consumed by the single-line editor rather than activating Submit. The preview updates as the text changes.

F1 identifies the control as `color text` and lists Ctrl+U, so the clearing affordance is discoverable in the running form.

## How its features are accessed

A minimal usage supplies the label:

```dart
SingleForm(
  onSubmit: (values) {},
  children: const [
    ColorTextInput(label: 'accent color'),
  ],
)
```

`initialValue` seeds exact notation text, and `width` shapes the editing surface:

```dart
ColorTextInput(
  label: 'accent color',
  initialValue: '#663399',
  width: 42,
)
```

Inside a `SingleForm`, `standaloneFocused` is ignored.

## What Submit emits

Submit emits the exact text as a `String` under the label—not a parsed color object:

```dart
// If the label is 'accent color':
values['accent color'] // type: String, e.g. 'rebeccapurple'
```

If the application wants a typed color answer rather than notation text, `ColorPaletteInput` expresses that different contract.
