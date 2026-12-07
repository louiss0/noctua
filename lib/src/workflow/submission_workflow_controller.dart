import 'dart:async';

import 'package:nocterm/nocterm.dart' show Listenable;

/// A framework-neutral validation issue reported by a consuming application.
///
/// Issues may target a form field via [label] or [path], carry a human-readable
/// [message], and optionally include a machine-readable [code] and [metadata]
/// for custom display adaptation.
final class ValidationIssue {
  const ValidationIssue({
    required this.message,
    this.label,
    this.path = const [],
    this.code,
    this.metadata = const {},
  });

  /// Human-readable description of the validation problem.
  final String message;

  /// Optional field label associated with this issue.
  final String? label;

  /// Optional path segments identifying the invalid value.
  final List<String> path;

  /// Optional machine-readable error code.
  final String? code;

  /// Optional adapter-defined metadata.
  final Map<String, Object?> metadata;

  /// The label used to locate a field in a `FormController`, if any.
  ///
  /// Uses [label] when provided, or joins [path] when non-empty.
  String? get resolvedLabel => label ?? (path.isEmpty ? null : path.join('.'));

  /// A display-friendly location string, or empty when unassociated.
  String get displayLocation => resolvedLabel ?? '';
}

/// The outcome of application-owned validation.
sealed class ValidationResult<TValidated> {
  const ValidationResult();
}

/// Validation succeeded and produced a typed domain payload [value].
final class ValidationSuccess<TValidated> extends ValidationResult<TValidated> {
  const ValidationSuccess(this.value);

  final TValidated value;
}

/// Validation failed with one or more [issues].
final class ValidationFailure<TValidated> extends ValidationResult<TValidated> {
  const ValidationFailure(this.issues);

  final List<ValidationIssue> issues;
}

/// The lifecycle phase of a submission workflow.
enum SubmissionWorkflowPhase {
  /// The user is editing the form (optionally with prior validation or
  /// operational error data).
  editing,

  /// Application validation is in flight.
  validating,

  /// The application operation is in flight.
  working,

  /// Validation and any operation completed successfully.
  succeeded,
}

/// Operational failure metadata captured during validation or operation execution.
final class SubmissionWorkflowError {
  const SubmissionWorkflowError({
    required this.message,
    this.error,
    this.stackTrace,
    this.canRetry = false,
  });

  /// Human-readable error summary.
  final String message;

  /// The underlying thrown error, if any.
  final Object? error;

  /// The stack trace associated with [error], if any.
  final StackTrace? stackTrace;

  /// Whether the workflow holds a validated payload that can be retried
  /// without revalidating.
  final bool canRetry;
}

/// Immutable snapshot of a [SubmissionWorkflowController]'s state.
final class SubmissionWorkflowState<TSubmission, TValidated, TResult> {
  const SubmissionWorkflowState({
    this.phase = SubmissionWorkflowPhase.editing,
    this.activeSubmission,
    this.validationIssues = const [],
    this.operationalError,
    this.validatedPayload,
    this.result,
    this.statusMessage,
  });

  /// The current workflow phase.
  final SubmissionWorkflowPhase phase;

  /// The submission snapshot associated with the current or most recent attempt.
  final TSubmission? activeSubmission;

  /// Field or form-level validation issues present while [phase] is
  /// [SubmissionWorkflowPhase.editing].
  final List<ValidationIssue> validationIssues;

  /// Operational failure present while [phase] is
  /// [SubmissionWorkflowPhase.editing].
  final SubmissionWorkflowError? operationalError;

  /// The most recent validated domain payload, retained for [retry].
  final TValidated? validatedPayload;

  /// The final workflow result when [phase] is
  /// [SubmissionWorkflowPhase.succeeded].
  final TResult? result;

  /// Optional status text shown while validating or working.
  final String? statusMessage;

  static const Object _unset = Object();

  /// Creates a copy with selected properties replaced.
  ///
  /// Nullable properties can be cleared by explicitly passing null; omitting
  /// them preserves the current value.
  SubmissionWorkflowState<TSubmission, TValidated, TResult> copyWith({
    SubmissionWorkflowPhase? phase,
    Object? activeSubmission = _unset,
    List<ValidationIssue>? validationIssues,
    Object? operationalError = _unset,
    Object? validatedPayload = _unset,
    Object? result = _unset,
    Object? statusMessage = _unset,
  }) {
    return SubmissionWorkflowState<TSubmission, TValidated, TResult>(
      phase: phase ?? this.phase,
      activeSubmission: identical(activeSubmission, _unset)
          ? this.activeSubmission
          : activeSubmission as TSubmission?,
      validationIssues: validationIssues ?? this.validationIssues,
      operationalError: identical(operationalError, _unset)
          ? this.operationalError
          : operationalError as SubmissionWorkflowError?,
      validatedPayload: identical(validatedPayload, _unset)
          ? this.validatedPayload
          : validatedPayload as TValidated?,
      result: identical(result, _unset) ? this.result : result as TResult?,
      statusMessage: identical(statusMessage, _unset)
          ? this.statusMessage
          : statusMessage as String?,
    );
  }

  bool get isEditing => phase == SubmissionWorkflowPhase.editing;
  bool get isValidating => phase == SubmissionWorkflowPhase.validating;
  bool get isWorking => phase == SubmissionWorkflowPhase.working;
  bool get isBusy => isValidating || isWorking;
  bool get isSucceeded => phase == SubmissionWorkflowPhase.succeeded;
  bool get canRetry =>
      isEditing &&
      (operationalError?.canRetry ?? false) &&
      validatedPayload != null;
}

/// Coordinates application-owned validation, asynchronous operations,
/// duplicate-submit protection, retry, and stale-generation cancellation
/// across single, paginated, and rotating forms.
class SubmissionWorkflowController<TSubmission, TValidated, TResult>
    implements Listenable {
  SubmissionWorkflowController({
    required this.validate,
    this.operation,
    this.onCancel,
    this.validatingMessage = 'Validating submission...',
    this.workingMessage = 'Submitting...',
    String Function(Object error, StackTrace stackTrace)? formatError,
  }) : assert(
         operation != null || <TValidated>[] is List<TResult>,
         'Provide an operation callback when TValidated is not assignable to TResult',
       ),
       _formatError = formatError ?? _defaultFormatError;

  final FutureOr<ValidationResult<TValidated>> Function(TSubmission submission)
  validate;
  final FutureOr<TResult> Function(TValidated validated)? operation;
  final FutureOr<void> Function()? onCancel;
  final String validatingMessage;
  final String workingMessage;
  final String Function(Object error, StackTrace stackTrace) _formatError;

  final _listeners = <void Function()>[];
  var _generation = 0;
  var _disposed = false;
  var _answersEditedSinceSubmission = false;
  var _state = SubmissionWorkflowState<TSubmission, TValidated, TResult>();

  /// The current workflow state.
  SubmissionWorkflowState<TSubmission, TValidated, TResult> get state => _state;

  /// Whether a semantic answer edit was observed after the active fixed
  /// submission was captured.
  ///
  /// The workflow layer uses this to reconcile edits made while validation
  /// or the operation is in flight once the workflow returns to editing.
  bool get answersEditedSinceSubmission => _answersEditedSinceSubmission;

  /// Whether a cancellation hook was provided by the consuming application.
  bool get supportsCancellation => onCancel != null;

  static String _defaultFormatError(Object error, StackTrace _) =>
      error.toString();

  /// Starts a submission workflow for [submission].
  ///
  /// Duplicate activations while [state.isBusy] are ignored.
  Future<void> submit(TSubmission submission) async {
    if (_disposed || _state.isBusy) {
      return;
    }
    final generation = ++_generation;
    _answersEditedSinceSubmission = false;
    _setState(
      SubmissionWorkflowState<TSubmission, TValidated, TResult>(
        phase: SubmissionWorkflowPhase.validating,
        activeSubmission: submission,
        statusMessage: validatingMessage,
      ),
    );

    try {
      final validationOrFuture = validate(submission);
      final ValidationResult<TValidated> validation;
      if (validationOrFuture is Future<ValidationResult<TValidated>>) {
        validation = await validationOrFuture;
      } else {
        validation = validationOrFuture;
      }
      if (_disposed || generation != _generation) {
        return;
      }
      switch (validation) {
        case ValidationFailure<TValidated>(issues: final issues):
          _setState(
            SubmissionWorkflowState<TSubmission, TValidated, TResult>(
              phase: SubmissionWorkflowPhase.editing,
              activeSubmission: submission,
              validationIssues: List.unmodifiable(issues),
            ),
          );
        case ValidationSuccess<TValidated>(value: final validated):
          await _runOperation(generation, submission, validated);
      }
    } catch (error, stackTrace) {
      if (_disposed || generation != _generation) {
        return;
      }
      _setState(
        SubmissionWorkflowState<TSubmission, TValidated, TResult>(
          phase: SubmissionWorkflowPhase.editing,
          activeSubmission: submission,
          operationalError: SubmissionWorkflowError(
            message: _formatError(error, stackTrace),
            error: error,
            stackTrace: stackTrace,
            canRetry: false,
          ),
        ),
      );
    }
  }

  Future<void> _runOperation(
    int generation,
    TSubmission submission,
    TValidated validated,
  ) async {
    final op = operation;
    if (op == null) {
      _setState(
        SubmissionWorkflowState<TSubmission, TValidated, TResult>(
          phase: SubmissionWorkflowPhase.succeeded,
          activeSubmission: submission,
          validatedPayload: validated,
          result: validated as TResult,
        ),
      );
      return;
    }

    _setState(
      SubmissionWorkflowState<TSubmission, TValidated, TResult>(
        phase: SubmissionWorkflowPhase.working,
        activeSubmission: submission,
        validatedPayload: validated,
        statusMessage: workingMessage,
      ),
    );

    try {
      final resultOrFuture = op(validated);
      final TResult result;
      if (resultOrFuture is Future<TResult>) {
        result = await resultOrFuture;
      } else {
        result = resultOrFuture;
      }
      if (_disposed || generation != _generation) {
        return;
      }
      _setState(
        SubmissionWorkflowState<TSubmission, TValidated, TResult>(
          phase: SubmissionWorkflowPhase.succeeded,
          activeSubmission: submission,
          validatedPayload: validated,
          result: result,
        ),
      );
    } catch (error, stackTrace) {
      if (_disposed || generation != _generation) {
        return;
      }
      _setState(
        SubmissionWorkflowState<TSubmission, TValidated, TResult>(
          phase: SubmissionWorkflowPhase.editing,
          activeSubmission: submission,
          validatedPayload: validated,
          operationalError: SubmissionWorkflowError(
            message: _formatError(error, stackTrace),
            error: error,
            stackTrace: stackTrace,
            canRetry: !_answersEditedSinceSubmission,
          ),
        ),
      );
    }
  }

  /// Records that the live form answers no longer necessarily match the
  /// fixed submission captured for the active workflow attempt.
  ///
  /// This is notification-only while work is in flight. When a retry payload
  /// is already visible, the retry is invalidated immediately so it cannot
  /// silently submit stale data.
  void noteAnswersEdited() {
    _answersEditedSinceSubmission = true;
    final error = _state.operationalError;
    if (_disposed || !_state.canRetry || error == null) {
      return;
    }
    _setState(
      _state.copyWith(
        operationalError: SubmissionWorkflowError(
          message: error.message,
          error: error.error,
          stackTrace: error.stackTrace,
          canRetry: false,
        ),
      ),
    );
  }

  /// Replaces the visible validation issues as correction feedback.
  ///
  /// This method never invokes the operation and never transitions the
  /// workflow to success; it only updates feedback while editing.
  void updateValidationFeedback(List<ValidationIssue> issues) {
    if (_disposed || !_state.isEditing) {
      return;
    }
    _setState(_state.copyWith(validationIssues: List.unmodifiable(issues)));
  }

  /// Records an operational failure raised by correction-feedback validation.
  ///
  /// Feedback exceptions are not field validation issues and never create a
  /// retryable payload by themselves.
  void recordOperationalError(Object error, StackTrace stackTrace) {
    if (_disposed || !_state.isEditing) {
      return;
    }
    _setState(
      _state.copyWith(
        operationalError: SubmissionWorkflowError(
          message: _formatError(error, stackTrace),
          error: error,
          stackTrace: stackTrace,
          canRetry: false,
        ),
      ),
    );
  }

  /// Retries the most recent failed operation using its stored validated
  /// payload, without revalidating.
  Future<void> retry() async {
    if (_disposed || !_state.canRetry) {
      return;
    }
    final submission = _state.activeSubmission as TSubmission;
    final validated = _state.validatedPayload as TValidated;
    final generation = ++_generation;
    await _runOperation(generation, submission, validated);
  }

  /// Cancels the in-flight validation or operation logically by invalidating
  /// its generation and invoking the optional cancellation hook.
  Future<void> cancel() async {
    if (_disposed || !_state.isBusy) {
      return;
    }
    _generation++;
    final submission = _state.activeSubmission;
    _setState(
      SubmissionWorkflowState<TSubmission, TValidated, TResult>(
        phase: SubmissionWorkflowPhase.editing,
        activeSubmission: submission,
      ),
    );
    final cancelHook = onCancel;
    if (cancelHook != null) {
      try {
        await cancelHook();
      } catch (_) {
        // Cancellation hook failures must not crash the TUI or revive the
        // invalidated generation.
      }
    }
  }

  /// Resets the workflow back to [SubmissionWorkflowPhase.editing], clearing
  /// any errors, issues, and results.
  void reset() {
    if (_disposed) {
      return;
    }
    _generation++;
    _setState(SubmissionWorkflowState<TSubmission, TValidated, TResult>());
  }

  void _setState(
    SubmissionWorkflowState<TSubmission, TValidated, TResult> next,
  ) {
    _state = next;
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }

  @override
  void addListener(void Function() listener) {
    _listeners.add(listener);
  }

  @override
  void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }

  void dispose() {
    _disposed = true;
    _generation++;
    _listeners.clear();
  }
}
