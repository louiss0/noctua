import 'dart:async';

/// A framework-neutral validation issue produced by application-owned
/// validation.
///
/// An issue may target a field by [label], by a [path] of segments, or
/// neither (a cross-field or whole-submission issue).
///
/// ### Field-targeted issue (`message`, `label`)
///
/// ```dart
/// const ValidationIssue(
///   label: 'host',
///   message: 'Host is required',
/// );
/// ```
///
/// ### Path-targeted issue (`path`)
///
/// ```dart
/// const ValidationIssue(
///   path: ['database', 'port'],
///   message: 'Port must be between 1 and 65535',
/// );
/// ```
///
/// ### Machine-readable details (`code`, `metadata`)
///
/// ```dart
/// const ValidationIssue(
///   label: 'host',
///   message: 'Host is already in use',
///   code: 'duplicate-host',
///   metadata: {'severity': 'error'},
/// );
/// ```
final class ValidationIssue {
  const ValidationIssue({
    required this.message,
    this.label,
    this.path = const [],
    this.code,
    this.metadata = const {},
  });

  /// Human-readable description of the problem.
  final String message;

  /// The field label the issue targets, when known.
  final String? label;

  /// Path segments locating the issue when it is not keyed by a label.
  final List<String> path;

  /// Optional machine-readable issue code.
  final String? code;

  /// Optional application-owned metadata.
  final Map<String, Object?> metadata;

  /// The label used to reveal and focus the targeted field, if any.
  String? get resolvedLabel => label ?? (path.isEmpty ? null : path.join('.'));

  /// The location shown before [message] in validation summaries.
  String get displayLocation => resolvedLabel ?? '';
}

/// The verdict returned by application-owned submission validation.
///
/// Validation does not transform the submission: on success the same fixed
/// submission object is passed to the form's success handler.
///
/// ```dart
/// ValidationResult validate(Map<String, Object?> values) {
///   if ((values['host'] as String?)?.isNotEmpty != true) {
///     return const ValidationFailure([
///       ValidationIssue(label: 'host', message: 'Required'),
///     ]);
///   }
///   return const ValidationSuccess();
/// }
/// ```
sealed class ValidationResult {
  const ValidationResult();
}

/// The submission is acceptable.
final class ValidationSuccess extends ValidationResult {
  const ValidationSuccess();
}

/// The submission is invalid; carries one or more [issues].
final class ValidationFailure extends ValidationResult {
  const ValidationFailure(this.issues);

  final List<ValidationIssue> issues;
}

/// Application-owned validation of a fixed submission.
typedef SubmissionValidator<TSubmission> = FutureOr<ValidationResult> Function(
  TSubmission submission,
);

/// Application-owned success handler invoked with the fixed submission after
/// validation succeeds.
///
/// The handler may return an optional success message. A null, empty, or
/// whitespace-only message produces no success chrome.
typedef SubmissionSuccessHandler<TSubmission> = FutureOr<String?> Function(
  TSubmission submission,
);

/// Application-owned hook invoked when the user cancels in-flight submission
/// work.
typedef SubmissionCancelHandler = FutureOr<void> Function();

/// Default status message shown while submission validation is pending.
const defaultValidatingMessage = 'Validating submission...';

/// Default status message shown while the success handler is pending.
const defaultProcessingMessage = 'Processing submission...';
