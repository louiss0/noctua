---
title: About UrlInput
description: The conceptual role of UrlInput in Noctua.
sidebar:
  label: UrlInput
  order: 5
---

`UrlInput` is exact text with a URL-shaped intention. It exists when a single form needs a location the user can type or paste, while the application remains responsible for deciding what kind of location is acceptable.

Imagine an integration-setup form. The user focuses `webhook`, pastes an endpoint, edits a path segment, and submits it. The field carries the endpoint text faithfully; it does not prove that the endpoint exists, uses HTTPS, or is reachable.

## What it expresses

The answer is the exact current `String`. The field does not parse the URL, normalize a scheme, encode characters, resolve redirects, append a trailing slash, or reject malformed input. Even a partially typed address remains exact text.

This is important because “URL” is often domain policy rather than mere syntax. One application may require absolute HTTPS URLs, another may accept host names, local network paths, or application-specific schemes. The control expresses the user's intended location text without deciding those rules.

## How it behaves in a single form

Tab and Shift+Tab move focus through the form. While the field is focused, printable keys insert text and Backspace deletes it. Plain Enter is consumed by the single-line editor and does not activate Submit.

No inline validation appears merely because the input lacks a scheme or contains malformed punctuation. F1 opens generated help, where the control is identified as `URL text`; that label communicates intent while preserving the validation boundary.

## How its features are accessed

A minimal form usage looks like any other single-line semantic text input:

```dart
SingleForm(
  onSubmit: (values) {},
  children: const [
    UrlInput(label: 'webhook'),
  ],
)
```

`initialValue` seeds a known endpoint or editable starting point:

```dart
UrlInput(
  label: 'repository',
  initialValue: 'https://example.com/noctua',
)
```

`placeholder` can show the shape the application expects, and `width` can accommodate long URLs:

```dart
UrlInput(
  label: 'webhook',
  placeholder: 'https://hooks.example.com/notify',
  width: 52,
)
```

These features communicate and shape editing; they do not validate or normalize the result. `standaloneFocused` affects standalone use only and is ignored by a `SingleForm`.

## What Submit emits

Submit emits the exact URL text as a `String` under the label:

```dart
// If the label is 'webhook':
values['webhook'] // type: String
```

The application decides whether to parse it, whether a scheme is required, whether the host is permitted, and whether reachability matters. Noctua's responsibility ends with faithful preservation and aggregation.
