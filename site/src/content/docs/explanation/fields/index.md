---
title: About field components
description: The shared ideas behind Noctua's field catalog.
---

Noctua's fields are not thin wrappers around terminal rendering. Each one is a small state-owning input machine. It knows how its control is edited, what counts as its current answer, how focus affects it, and how that answer should be exposed to a form.

This is why fields can work both inside forms and standalone. A form can aggregate them, but it does not create their behavior. The behavior belongs to the field itself.

## State ownership is the center of the design

Terminal input is full of states that are not yet valid application data. A date can be partly typed. A multi-select can have a temporary uncommitted selection. A numeric text field can contain only a minus sign. A file path can point nowhere. A color input can contain half of a hex value.

Noctua preserves those states rather than forcing every keystroke through a domain model. The field owns the messy reality of editing. The application receives the answer only when it asks for it, usually through form submission.

A label connects that editing control to the form. It is visible to the user, identifies the field, and becomes the key in the submission map. A descriptive label is therefore part of the application's data contract, not just interface copy.

## Validation remains outside the field

Most Noctua fields do not reject bad input. Semantic fields such as email, URL, telephone, numeric text, file path, and color text preserve exactly what was typed so application validation can inspect it later.

This design keeps validation close to the domain. The library does not know whether an empty answer is allowed, whether a path must already exist, whether a port must be below a specific bound, or whether a malformed value is a fatal error. The consuming application does.

## Text fields preserve exact input

Text fields are the clearest expression of the ownership boundary. `TextInput` and `MultilineTextInput` preserve exact text, including whitespace, punctuation, empty input, and unfinished input. In a multiline control, Enter belongs to editing because inserting a newline is the user's intent.

Semantic text fields such as `EmailInput`, `UrlInput`, and `TelephoneInput` communicate the kind of text expected, but their names do not prove correctness. Validation rules belong to the application because one application's invalid URL may be another application's acceptable host name.

Other text fields specialize presentation or assistance. `PasswordInput` masks what is displayed without changing the underlying answer. `SearchInput` favors quick editing and clearing. `SuggestedTextInput` offers application-supplied suggestions while still allowing unmatched free text. Suggestions are assistance, not a closed choice list.

## Choice fields separate language from values

Choice fields are for answers drawn from a controlled set of possibilities. A `ChoiceOption` separates the visible label from the typed application value. The interface can use natural language while submissions carry stable identifiers, enums, IDs, or richer values.

Single-choice and multiple-choice controls make different promises. A single-choice answer is at most one value or null. A multiple-choice answer is an ordered list or null; selection order is preserved because it can be meaningful. Null also matters: “not answered yet” is not necessarily the same as an explicitly empty answer.

Noctua offers always-visible and compact variants. `RadioList` and `CheckboxGroup` invite comparison because the options remain visible. `CompactSingleSelect` and `CompactMultiSelect` privilege density by hiding options until the control is opened. In the compact multi-select, toggling builds a temporary selection while expanded; Enter commits it, while Escape or focus loss cancels uncommitted changes.

## Boolean fields distinguish state from intent

`CheckboxField` and `SwitchField` are strict boolean controls: their answer is either false or true. The difference between them is metaphorical. A checkbox reads like an independent selection or acknowledgement; a switch reads like a persistent setting being turned off or on.

`YesNoField` is different. It emits `bool?`, where null means the user has not committed to either answer. That third state matters when false is a real negative decision rather than merely the absence of a positive one. “Enable notifications” can be a switch. “Delete the backup?” benefits from knowing whether the user explicitly said no or has not answered.

## Numeric fields separate text from typed adjustment

Numbers enter an application in two ways. Sometimes the user writes numeric text whose exact characters matter. Sometimes the user adjusts a typed numeric value within a control.

`NumericTextField` belongs to the first model. It emits exact text, preserving leading zeroes, signs, malformed input, and unfinished input. Optional keyboard stepping can interpret the text numerically, but typing itself remains text.

Steppers and ranges belong to the second model. `IntegerStepperField` and `DecimalStepperField` emit typed values and are appropriate when the user is tuning a number. `IntegerRangeField` and `DecimalRangeField` make position within a bounded interval visible, which helps when endpoints explain the answer. Bounds and steps shape interaction; they do not replace domain validation.

## Date and time fields represent civil time honestly

Date and time input is easy to misrepresent. A calendar date is not a timestamp, and a local date-time is not automatically an instant in UTC. Noctua therefore uses zoneless civil types: `Date`, `Month`, `Week`, `Time`, and `LocalDateTime`.

These values describe calendar and clock concepts as people write them, without silently attaching a time zone or offset. Applications can combine them with zone information later when they genuinely need an instant.

The fields use segmented editing. Raw segments preserve blank and partial input, while a typed civil value is available only when the segments are complete and calendar-correct. This keeps “not finished” distinct from a complete answer and avoids pretending that malformed text is a date.

## File fields represent paths, not file contents

File fields answer with paths. They do not load file contents merely because a path was typed or selected.

`FilePathValue` preserves the exact path string and records the expected kind of filesystem entity: file, directory, or any entity. Exactness matters because paths can be relative, platform-specific, partially typed, or intentionally nonexistent when the user is choosing an output location.

Typed inputs favor precision: `FilePathInput` and `MultiFilePathInput` are useful when paths are known, pasted, generated, or ordered. Picker inputs favor discovery: `FilePickerInput` and `MultiFilePickerInput` let the user browse the filesystem inside the terminal.

Existence and permissions are domain rules. An input file usually must exist; an output file often must not; a directory may need to be created. The field preserves the path faithfully so the application can apply the rule appropriate to its workflow.

## Color fields balance notation and curation

Color input has two competing pressures. Users may need the precision of color notation, while applications often want choices constrained to a deliberate palette.

`RgbColor` is the shared immutable color type. It represents red, green, blue, and optional alpha independently of Nocterm's rendering color type. It can parse bounded CSS-inspired notation, including hex forms, RGB/RGBA functions, HSL/HSLA functions, and named colors.

`ColorTextInput` favors expressiveness: the user can enter notation directly, parsing powers a live preview, and the answer remains the exact typed text. `ColorPaletteInput` favors intentional choice: the application presents curated swatches and the answer is a typed `RgbColor`. Neither is universally better. Free notation is powerful but permissive; palettes are clear but restrictive. The right model depends on whether the application is collecting an exact color or guiding a designed choice.


## Individual component explanations

### Text

- [TextInput](/explanation/fields/text/text-input/)
- [MultilineTextInput](/explanation/fields/text/multiline-text-input/)
- [SearchInput](/explanation/fields/text/search-input/)
- [EmailInput](/explanation/fields/text/email-input/)
- [UrlInput](/explanation/fields/text/url-input/)
- [TelephoneInput](/explanation/fields/text/telephone-input/)
- [PasswordInput](/explanation/fields/text/password-input/)
- [SuggestedTextInput](/explanation/fields/text/suggested-text-input/)

### Choice

- [RadioList](/explanation/fields/choice/radio-list/)
- [CompactSingleSelect](/explanation/fields/choice/compact-single-select/)
- [CheckboxGroup](/explanation/fields/choice/checkbox-group/)
- [CompactMultiSelect](/explanation/fields/choice/compact-multi-select/)

### Boolean

- [CheckboxField](/explanation/fields/boolean/checkbox-field/)
- [SwitchField](/explanation/fields/boolean/switch-field/)
- [YesNoField](/explanation/fields/boolean/yes-no-field/)

### Numeric

- [NumericTextField](/explanation/fields/numeric/numeric-text-field/)
- [IntegerStepperField](/explanation/fields/numeric/integer-stepper-field/)
- [DecimalStepperField](/explanation/fields/numeric/decimal-stepper-field/)
- [IntegerRangeField](/explanation/fields/numeric/integer-range-field/)
- [DecimalRangeField](/explanation/fields/numeric/decimal-range-field/)

### Date and time

- [DateField](/explanation/fields/date-time/date-field/)
- [MonthField](/explanation/fields/date-time/month-field/)
- [WeekField](/explanation/fields/date-time/week-field/)
- [TimeField](/explanation/fields/date-time/time-field/)
- [LocalDateTimeField](/explanation/fields/date-time/local-date-time-field/)

### File

- [FilePathInput](/explanation/fields/file/file-path-input/)
- [MultiFilePathInput](/explanation/fields/file/multi-file-path-input/)
- [FilePickerInput](/explanation/fields/file/file-picker-input/)
- [MultiFilePickerInput](/explanation/fields/file/multi-file-picker-input/)

### Color

- [ColorTextInput](/explanation/fields/color/color-text-input/)
- [ColorPaletteInput](/explanation/fields/color/color-palette-input/)

## Read fields by their editing model

The field catalog becomes easier to understand when you ask how an answer is produced, not merely what type it has. Typed text preserves uncertainty. Choices constrain possibility. Boolean controls distinguish definite state from explicit intent. Numeric controls either preserve numeric text or adjust typed values. Date and time fields construct civil values through segments. File fields preserve paths without assuming filesystem policy. Color fields mediate between expression and curation.

That editing model is the conceptual unit. Once it is clear, individual component names become predictable.
