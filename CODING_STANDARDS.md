# Coding standards

Judgement calls for review. Anything a formatter, analyzer, or test can enforce belongs there instead.

## State mutation during build

Compute layout-dependent state before build or during layout proper. Mutating component state inside a build method is fragile: build ordering is not guaranteed, and the mutation is invisible to readers of the state flow. Reviewers should flag it unless the measurement genuinely cannot be known earlier.

Known accepted instance: `_currentResultExtent` in `lib/src/fields/filter_choice_fields.dart` is cached during `_pickerPlacement` because the picker extent depends on render-object geometry that only exists during layout. Do not re-flag it; do treat it as the ceiling of what is acceptable, not a pattern to copy.
