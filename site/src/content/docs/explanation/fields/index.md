---
title: About field components
description: The shared ideas behind Noctua's field catalog.
---

Noctua's fields are small state-owning input machines. Each one knows how its control is edited, what structure its answer has, how focus affects it, and how that answer is exposed to a form.

This is why fields can work both inside forms and standalone. A form aggregates them, but it does not create their behavior. The behavior belongs to the field itself.

## Structure belongs to the field

Structural input enforcement means a field prevents input that cannot represent its answer type. A numeric input rejects letters and malformed punctuation. A date field understands calendar-dependent segments. A color input uses one explicit notation grammar rather than guessing among hidden formats.

Blank and honestly incomplete editing states still emit `null`; the field does not decide whether the application requires an answer. Silent rewriting is also outside the contract: insertion is applied exactly and atomically, or rejected with visible feedback.

## Validation remains application-owned

Structure is not domain correctness. Noctua does not know whether a port is useful, a date is in the acceptable scheduling window, a file must already exist, or a color is approved by a design system. Those decisions stay in the consuming application and its validation layer.

Forms still emit one label-keyed `Map<String, Object?>`. The runtime type of each value is determined by its field contract.

## The catalog

### Text

- [TextInput](/explanation/fields/text/text-input/) and [MultilineTextInput](/explanation/fields/text/multiline-text-input/) preserve exact free text, with optional application-supplied suggestions that remain assistance rather than a closed choice constraint.
- [PasswordInput](/explanation/fields/text/password-input/) masks presentation without changing the answer.

### Boolean

- [CheckboxField](/explanation/fields/boolean/checkbox-field/) and [SwitchField](/explanation/fields/boolean/switch-field/) are strict `bool` controls.
- [ConfirmField](/explanation/fields/boolean/confirm-field/) emits one of two configured words (`String?`) so an unanswered prompt stays distinct from either explicit response; its default words come from `YesNo.yes.name` and `YesNo.no.name`.

### Choice

- [Select](/explanation/fields/choice/select/) is the always-visible single-choice control.
- [MultiSelect](/explanation/fields/choice/multi-select/) is the always-visible ordered multi-choice control.

### Numeric

- [IntegerInput](/explanation/fields/numeric/integer-input/) and [DecimalInput](/explanation/fields/numeric/decimal-input/) enforce canonical ASCII numeric text and emit typed-or-null answers.
- [IntegerField](/explanation/fields/numeric/integer-field/) and [DecimalField](/explanation/fields/numeric/decimal-field/) are typed adjustment controls with optional bounds, steps, and tracks.

### Date and time

- [DateField](/explanation/fields/date-time/date-field/) emits a calendar-correct `Date` or `null`.
- [TimeField](/explanation/fields/date-time/time-field/) emits a structurally valid `Time` or `null`.

### File

- [SingleFilePickerField](/explanation/fields/file/single-file-picker-field/) selects one path through filesystem browsing.
- [MultiFilePickerField](/explanation/fields/file/multi-file-picker-field/) accumulates ordered selected paths through the same browsing model.

### Color

- [ColorInput](/explanation/fields/color/color-input/) uses an explicit hex or channel grammar and emits `RgbColor?`.
- [ColorPaletteField](/explanation/fields/color/color-palette-field/) emits a typed color from curated application choices.

## Migration from the first catalog

The redesign is intentionally hard-breaking. Semantic exact-text aliases were removed; use `TextInput` plus application validation for email, URLs, telephone numbers, and search text. `SuggestedTextInput` was removed as a separate component; use the optional `suggestions` parameter on `TextInput` or `MultilineTextInput`. Compact selects were removed; use `Select` or `MultiSelect`. Numeric text, stepper, and range types were replaced by the four numeric inputs and controls above. Month, week, and local date-time fields were removed. Typed path strings were replaced by picker-based file fields. Free-notation color text was replaced by explicit-mode `ColorInput`, and palette input is now `ColorPaletteField`.

Reusable structural primitives are exported for application-specific fields when the built-in catalog does not fit a domain.
