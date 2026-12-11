# Fold text suggestions into exact text inputs

Status: accepted

ADR-0004 kept `SuggestedTextInput` as a fourth exact-text component because suggestions were a distinct assisted editing surface. In use, that separation duplicated the `TextInput` editing model without changing the answer contract: every assisted field still emitted exact free text, and suggestions never became a closed choice constraint. The catalog therefore implied a stronger component boundary than the editing model actually had.

`SuggestedTextInput` is removed as a public field component. `TextInput` and `MultilineTextInput` instead accept an optional `suggestions` list. Suggestions remain application-supplied assistance rather than validation or structure: accepting one replaces the current answer with the suggestion insertion value, while unmatched free text remains submittable. In multiline editors, suggestion arrow navigation must not steal ordinary interior vertical cursor movement.

The alternative of keeping a separate component was rejected because it multiplied catalog concepts, documentation, visuals, ASCII support rules, and generated-help cases for a parameterizable behavior. The alternative of turning suggestions into a choice control was rejected because that would violate the exact-text editing model and application-owned validation boundary.

This is a hard-breaking catalog reduction from 19 to 18 public field types. Consumers migrate by replacing `SuggestedTextInput(...)` with `TextInput(..., suggestions: ...)`; multiline text can use the same parameter when whole-answer suggestions are useful.
