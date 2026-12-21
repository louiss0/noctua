/// Noctua: reusable terminal input components and form composition for Nocterm.
///
/// Field components own their editing and answer state. Forms are
/// composition plus aggregation: they read live component values by label
/// and own a submission pipeline that captures one fixed map when the user
/// activates Submit, runs application-owned validation, and then invokes the
/// application-owned success handler.
///
/// ```dart
/// import 'package:nocterm/nocterm.dart';
/// import 'package:noctua/noctua.dart';
///
/// SingleForm(
///   validate: (values) => values['name'] == ''
///       ? const ValidationFailure([
///           ValidationIssue(label: 'name', message: 'Required'),
///         ])
///       : const ValidationSuccess(),
///   onSuccess: (values) => 'Saved ${values['name']}',
///   children: const [
///     TextInput(label: 'name'),
///     CheckboxField(label: 'subscribe'),
///   ],
/// );
/// ```
library;

export 'src/ascii/ascii_control_border_arrangement.dart';
export 'src/ascii/ascii_frame_glyphs.dart';
export 'src/ascii/ascii_presets.dart';
export 'src/ascii/ascii_skin.dart';
export 'src/ascii/ascii_theme_profile.dart';
export 'src/ascii/ascii_theme_scope.dart';
export 'src/ascii/ascii_treatments.dart';
export 'src/core/form_controller.dart' hide focusFormControllerParticipant;
export 'src/core/form_interaction.dart'
    hide
        FormEditingSurfaceBuilder,
        FormEditingSurfaceHost,
        FormEditingSurfaceScope;
export 'src/core/form_layout.dart';
export 'src/core/form_scope.dart';
export 'src/core/form_field.dart';
export 'src/core/structural_input.dart';
export 'src/core/structural_text_input_field.dart';
export 'src/core/form_action.dart'
    hide FormActionFocusGroup, FormActionFocusTracker;
export 'src/core/field_shell.dart';
export 'src/forms/field_set.dart';
export 'src/forms/single_form.dart';
export 'src/forms/paginated_form.dart';
export 'src/forms/rotating_form.dart';
export 'src/fields/text_fields.dart';
export 'src/fields/choice_fields.dart';
export 'src/fields/transfer_field.dart';
export 'src/fields/filter_choice_fields.dart';
export 'src/fields/boolean_fields.dart';
export 'src/fields/numeric_fields.dart';
export 'src/fields/date_time_fields.dart';
export 'src/fields/file_fields.dart';
export 'src/fields/color_fields.dart';
export 'src/fields/color_input.dart';
export 'src/presentation/field_text.dart';
export 'src/presentation/form_note.dart';
export 'src/presentation/form_review.dart'
    hide
        FormReviewRegistrationScope,
        PaginatedFormReviewRegistrationScope,
        validateLiveFormReview,
        validateNoChildFormReview;
export 'src/pipeline/submission_feedback.dart' show ValidationSummary;
export 'src/pipeline/validation.dart'
    hide defaultProcessingMessage, defaultValidatingMessage;
