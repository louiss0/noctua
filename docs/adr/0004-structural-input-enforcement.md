# Structural input enforcement without validation ownership

Status: accepted

Amended in part by [ADR-0005](0005-fold-text-suggestions-into-exact-text-inputs.md): `SuggestedTextInput` was later folded into `TextInput` and `MultilineTextInput`, reducing the target catalog to 18 public field types.

Amended in part by the choice/confirmation field rename: `RadioList` and `CheckboxGroup` became `Select` and `MultiSelect` with configurable marker styles, and `YesNoField` became the word-emitting `ConfirmField`. The catalog size and structural-input philosophy are unchanged. `Select` and `MultiSelect` are deliberate exceptions to the `Input`/`Field` suffix rule because those names are the public editing-model terms requested for the choice API.

## Context

Noctua's first catalog was validation-agnostic but structurally permissive. Exact-text components honestly preserved whatever the terminal user typed, yet semantic-looking components such as `EmailInput`, `UrlInput`, `TelephoneInput`, and `SearchInput` used the same editing model as `TextInput` while implying stronger guarantees. `NumericTextField` and `ColorTextInput` also emitted raw strings even when their names suggested typed numeric or color answers. The result was a large component catalog, duplicated editing models, inconsistent submission values, and repeated structural parsing in consuming applications.

This redesign must not weaken the library's central philosophy: **validation belongs to the consuming application**. Noctua must not decide whether a value is required, allowed, meaningful, safe, or acceptable for a domain. At the same time, the person typing into a terminal form should not be able to submit structurally wrong data when the control can honestly prevent it. Those are different responsibilities: structure belongs to the field component; validity belongs to the consuming application.

## Decision

### Validation remains application-owned

The consuming application continues to own validation, normalization policy, side effects, and acceptance or rejection behavior. Noctua does not become a validation framework, does not require a schema library, does not add a Zema dependency to its core API, and does not silently normalize or rewrite answers. Requiredness, numeric ranges meaningful to the domain, minimum selection counts, filesystem permissions, business rules, and operational failure handling remain outside field components.

Forms remain composition and aggregation. They still emit label-keyed `Map<String, Object?>` submission maps. The redesign guarantees runtime answer shape inside those maps; it does not attempt compile-time typed access or schema-derived form types.

### Field components own structural input enforcement

A field component makes incorrect input structure impossible where its editing model can honestly do so. Structural input enforcement covers the alphabet, grammar, completeness state, and runtime answer shape of input. It does not cover domain validity. For example, a numeric input can guarantee `int`, `double`, or null; only the consuming application can decide whether a particular number is an acceptable port, age, or price.

Structured fields use the enforcement mechanism that fits their grammar: constrained keyboards for simple alphabets, fixed masks or ordered segments for fixed grammars, typed channel editors for compositional values, and picker controls when selection from a constrained universe is more honest than typed syntax. Forbidden keys are rejected with brief inline feedback. Invalid pasted or programmatic insertions are rejected atomically rather than filtered into different input. Invalid structured initial values are configuration errors. Fields do not silently auto-correct what the terminal user typed.

Exact free text remains a first-class editing model. `TextInput`, `MultilineTextInput`, `PasswordInput`, and `SuggestedTextInput` remain unconstrained because names, descriptions, secrets, queries, and other open-ended values cannot be structurally constrained without lying about the domain.

Structured submissions emit typed values or null. Blank or incomplete structured input is represented as null; malformed strings are not emitted as fake typed answers. Raw segments and editing details may remain available through field state or controller introspection, but they do not pollute the ordinary submission map.

### Reduce the catalog to honest editing models

The target catalog has 19 public field types:

- exact text: `TextInput`, `MultilineTextInput`, `PasswordInput`, `SuggestedTextInput`;
- boolean: `CheckboxField`, `SwitchField`, `YesNoField`;
- choice: `RadioList`, `CheckboxGroup`;
- numeric: `IntegerInput`, `DecimalInput`, `IntegerField`, `DecimalField`;
- date/time: `DateField`, `TimeField`;
- file: `SingleFilePickerField`, `MultiFilePickerField`;
- color: `ColorInput`, `ColorPaletteField`.

`Input` names typed entry surfaces; `Field` names controls whose primary interaction is not typing. Internally shared implementations are preferred where interaction differs but answer structure is the same.

The redesign removes or replaces components whose names imply structure they do not enforce, duplicate another editing model, or cost more maintenance than their terminal UX justifies:

- `SearchInput`, `EmailInput`, `UrlInput`, and `TelephoneInput` are removed rather than kept as misleading exact-text aliases;
- `CompactSingleSelect` and `CompactMultiSelect` are removed in favor of always-visible choice controls;
- `NumericTextField`, `IntegerStepperField`, `DecimalStepperField`, `IntegerRangeField`, and `DecimalRangeField` are replaced by typed integer/decimal inputs and non-typed integer/decimal controls;
- `MonthField`, `WeekField`, and `LocalDateTimeField` are removed, leaving the broadly useful `DateField` and `TimeField`;
- typed file-path inputs are removed; picker-based single and multi file fields share implementation;
- `ColorTextInput` and `ColorPaletteInput` are replaced by typed color input and palette field facades over shared color logic.

Numeric text uses a strict canonical ASCII grammar: optional leading minus, digits, and for decimal values one decimal point with digits on both sides. Exponents, thousands separators, plus signs, Unicode digits, `.5`, and `5.` are not complete canonical forms. Numeric bounds belong to inherently bounded stepper/range controls; free numeric text guarantees grammar and type, not domain range.

`DateField` uses ordered dependency-aware segments so calendar structure can be enforced honestly. `ColorInput` uses explicit hex6/hex8, RGB-channel, and HSL-channel grammars rather than one union text box. Hex shorthand and hidden convenience parsing are not part of the structural contract; accepted forms must be explicit, while typed output is canonical by design. File pickers provide typed paths selected through filesystem UI, but they do not guarantee permanent existence because filesystem state can change after selection.

Reusable structural-input primitives are public extension points so applications can build custom constrained fields without reimplementing masked insertion, rejection feedback, structural state, or segmented editing. Form-level structural-status presentation is deferred; `SingleForm`, `PaginatedForm`, and `RotatingForm` presentation remains unchanged in the first redesign.

## Considered options

- **Application-only validation with the existing catalog**: rejected because semantic-looking fields continued to emit malformed raw text and pushed repetitive structural parsing into every consumer.
- **A validation framework or schema-driven form layer**: rejected because validation policy is inherently application-owned and would compromise the library's boundary.
- **Silent normalization or rewriting**: rejected because rewriting terminal user input hides intent and makes exact editing untrustworthy.
- **Blocking submission for structural incompleteness**: rejected for the first redesign because requiredness is not structural knowledge; blank may be legitimate and only the consuming application knows whether it is acceptable.
- **Compile-time typed form results**: rejected as unnecessary scope. Runtime answer shape is guaranteed, while the familiar raw submission-map contract remains.

## Consequences

- The philosophy becomes sharper, not weaker: **the consuming application validates; field components prevent structurally wrong input where prevention is honest**.
- The catalog shrinks from 31 public field types to 19 while preserving distinct editing models rather than visual aliases.
- This is a hard-breaking redesign. Compatibility aliases are not required because compatibility cost was explicitly accepted.
- Applications still must validate. Noctua cannot know that a required field is blank, a port is out of range, a selected file still exists, or a well-formed value violates a business rule.
- Null remains ambiguous between blank and incomplete in submission maps. Applications that care can inspect field state or enforce requiredness during validation.
- Runtime answer types become more predictable, but consumers still perform type lookup through label-keyed maps and remain responsible for correct casts or schema access.
- ASCII treatments, examples, documentation, tests, visual snapshots, and generated help must be revised around the smaller catalog and new structural editing behavior.
