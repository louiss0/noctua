---
title: About field components
description: Why Noctua's fields exist and how each one contributes a label and value to a form's map.
---

Every Noctua field has one core job: help build a `Map<String, Object?>` by pairing its **label** (the key) with its current **value**.

In a form, that label is not just a prompt on screen—it is the contract between the control and the submitted map. Each field owns the messy work of turning terminal keystrokes into one clean value for its key: tracking cursor position, partial edits, highlighted options, selection order, filesystem browsing, or color channels. Because that state lives inside the field itself, fields work both inside forms and on their own.

## Preventing improper keyboard input

Noctua separates **input structure** from **domain validation**:

- **The field blocks improper keyboard input.** A field refuses keystrokes that cannot belong to its answer shape. `IntegerInput` and `DecimalInput` reject letters and stray punctuation. `DateField` and `TimeField` edit calendar and clock values through fixed-width segments. `ColorInput` follows one explicit notation grammar instead of guessing. Insertion is applied atomically or rejected with visible feedback—never silently rewritten.
- **The application owns validation.** Blocking bad keystrokes does not mean deciding whether an answer is acceptable for your domain. Nullable structured fields emit `null` for blank or incomplete input; non-nullable fields use explicit empty-state contracts rather than becoming `null`. Noctua never decides whether a field is required, whether a port is open, or whether a date falls in the right window. Those rules belong to the consuming application.

:::tip[Custom domain fields]
When the built-in catalog does not fit a domain, Noctua exports reusable structural primitives so you can build application-specific fields that follow the same label-and-value contract.
:::

## How each family shapes its value

Every field emits a predictable runtime type for its key in the submission map:

### Text

- [TextInput](/explanation/fields/text/text-input/) and [MultilineTextInput](/explanation/fields/text/multiline-text-input/) emit exact free text (`String`), with optional `suggestions` that assist typing without locking the user into a closed list.
- [PasswordInput](/explanation/fields/text/password-input/) masks characters on screen while emitting the exact `String`.

### Boolean

- [CheckboxField](/explanation/fields/boolean/checkbox-field/) and [SwitchField](/explanation/fields/boolean/switch-field/) always emit a strict `bool`.
- [ConfirmField](/explanation/fields/boolean/confirm-field/) emits one of two configured words (`String?`) so an unanswered prompt stays distinct from either explicit response; its default words come from `YesNo.yes.name` and `YesNo.no.name`.

### Choice

- [Select](/explanation/fields/choice/select/) emits one selected option value (`T?`) from an always-visible list.
- [MultiSelect](/explanation/fields/choice/multi-select/) emits a `List<T>?` preserving the exact order in which options were selected. `null` means unanswered or cleared; toggling selected options back off can emit an empty list, which remains distinct from `null`.

### Numeric

- [IntegerInput](/explanation/fields/numeric/integer-input/) and [DecimalInput](/explanation/fields/numeric/decimal-input/) enforce canonical ASCII numeric text and emit `int?` or `double?`.
- [IntegerField](/explanation/fields/numeric/integer-field/) and [DecimalField](/explanation/fields/numeric/decimal-field/) emit typed `int` or `double` values adjusted with steps, optional bounds, and tracks.

### Date and time

- [DateField](/explanation/fields/date-time/date-field/) emits a calendar-correct `Date?`.
- [TimeField](/explanation/fields/date-time/time-field/) emits a structurally valid `Time?`.

### File

- [SingleFilePickerField](/explanation/fields/file/single-file-picker-field/) emits one `FilePathValue?` chosen by browsing the filesystem.
- [MultiFilePickerField](/explanation/fields/file/multi-file-picker-field/) emits an ordered `List<FilePathValue>` of browsed paths, or an empty list when nothing is selected.

### Color

- [ColorInput](/explanation/fields/color/color-input/) enforces an explicit hex or channel grammar and emits `RgbColor?`.
- [ColorPaletteField](/explanation/fields/color/color-palette-field/) emits a typed color (`RgbColor?`) chosen from curated swatches.
