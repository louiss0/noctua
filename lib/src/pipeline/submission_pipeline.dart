import 'dart:async';

import 'package:nocterm/nocterm.dart';

import '../core/form_controller.dart';
import 'validation.dart';

/// The coarse phase of a form-owned submission pipeline.
enum SubmissionPipelinePhase { editing, validating, processing }

/// The most recent settled outcome of a submit or retry attempt.
enum SubmissionPipelineOutcome {
  none,
  validationFailed,
  validationError,
  processingFailed,
  succeeded,
}

/// An operational failure: an exception thrown by validation, feedback
/// validation, or the success handler.
final class SubmissionPipelineError {
  const SubmissionPipelineError({
    required this.message,
    required this.error,
    required this.stackTrace,
  });

  final String message;
  final Object error;
  final StackTrace stackTrace;
}

/// Non-generic read and command surface of a form-owned submission pipeline
/// consumed by pipeline feedback presentation and reviews.
///
/// This is an internal coordinator; it is not exported from the package.
abstract class SubmissionPipelineView implements Listenable {
  SubmissionPipelinePhase get phase;
  SubmissionPipelineOutcome get outcome;
  bool get isBusy => phase != SubmissionPipelinePhase.editing;
  String get statusMessage;
  String? get contextLabel;
  List<ValidationIssue> get validationIssues;
  SubmissionPipelineError? get operationalError;
  bool get canRetry;
  String? get successMessage;
  bool get supportsCancellation;
  FormController get formController;

  /// Whether an opted-in live review currently hosts pipeline feedback.
  bool get hasReviewSurface;

  /// Whether any feedback is currently visible.
  bool get hasFeedback =>
      isBusy ||
      validationIssues.isNotEmpty ||
      operationalError != null ||
      successMessage != null;

  void submit();
  void retry();
  void cancel();

  /// Registers an opted-in live review as the feedback surface. Throws a
  /// [StateError] when another live review of the same form already opted in.
  Object registerReviewSurface();
  void unregisterReviewSurface(Object token);
}

/// The single internal submission-pipeline coordinator shared by every form
/// type. Each form instance owns exactly one.
class SubmissionPipeline<TSubmission> extends SubmissionPipelineView {
  SubmissionPipeline({
    required this.formController,
    required this.capture,
    required this.readCurrent,
    required this.onSuccess,
    this.validate,
    this.feedbackValidator,
    this.onCancel,
    this.validatingMessage = defaultValidatingMessage,
    this.processingMessage = defaultProcessingMessage,
    this.describeContext,
  }) {
    formController.addAnswerChangeListener(_handleAnswerChange);
    formController.addListener(_handleStructureChange);
  }

  @override
  final FormController formController;

  /// Captures the fixed submission when Submit is activated.
  final TSubmission Function() capture;

  /// Reads the live equivalent of [active], or null when its context no
  /// longer exists.
  final TSubmission? Function(TSubmission active) readCurrent;

  /// Optional label identifying the active submission context.
  final String? Function(TSubmission submission)? describeContext;

  SubmissionValidator<TSubmission>? validate;
  SubmissionValidator<TSubmission>? feedbackValidator;
  SubmissionSuccessHandler<TSubmission> onSuccess;
  SubmissionCancelHandler? onCancel;
  String validatingMessage;
  String processingMessage;

  final _listeners = <void Function()>[];
  var _phase = SubmissionPipelinePhase.editing;
  var _outcome = SubmissionPipelineOutcome.none;
  TSubmission? _active;
  var _hasActive = false;
  var _issues = const <ValidationIssue>[];
  SubmissionPipelineError? _error;
  var _retryable = false;
  String? _successMessage;
  var _generation = 0;
  var _editedSinceCapture = false;
  var _disposed = false;

  var _feedbackSessionActive = false;
  var _feedbackGeneration = 0;
  var _feedbackInFlight = false;
  var _feedbackPending = false;

  Object? _reviewSurface;

  @override
  SubmissionPipelinePhase get phase => _phase;

  @override
  SubmissionPipelineOutcome get outcome => _outcome;

  @override
  String get statusMessage => _phase == SubmissionPipelinePhase.validating
      ? validatingMessage
      : processingMessage;

  @override
  String? get contextLabel {
    final describe = describeContext;
    if (describe == null || !_hasActive) {
      return null;
    }
    return describe(_active as TSubmission);
  }

  @override
  List<ValidationIssue> get validationIssues => _issues;

  @override
  SubmissionPipelineError? get operationalError => _error;

  @override
  bool get canRetry =>
      !isBusy && _error != null && _retryable && !_editedSinceCapture;

  @override
  String? get successMessage => _successMessage;

  @override
  bool get supportsCancellation => onCancel != null;

  @override
  bool get hasReviewSurface => _reviewSurface != null;

  @override
  void addListener(void Function() listener) => _listeners.add(listener);

  @override
  void removeListener(void Function() listener) => _listeners.remove(listener);

  void _notify() {
    if (_disposed) {
      return;
    }
    for (final listener in List<void Function()>.of(_listeners)) {
      if (_listeners.contains(listener)) {
        listener();
      }
    }
  }

  @override
  Object registerReviewSurface() {
    if (_reviewSurface != null) {
      throw StateError(
        'Only one live FormReview per form may set showsSubmissionStatus.',
      );
    }
    final token = Object();
    _reviewSurface = token;
    _notifyAfterFrame();
    return token;
  }

  @override
  void unregisterReviewSurface(Object token) {
    if (identical(_reviewSurface, token)) {
      _reviewSurface = null;
      _notifyAfterFrame();
    }
  }

  void _notifyAfterFrame() {
    SchedulerBinding.instance.addPostFrameCallback((_) => _notify());
  }

  void _invalidateFeedback() {
    _feedbackGeneration++;
    _feedbackPending = false;
  }

  @override
  void submit() {
    if (_disposed || isBusy) {
      return;
    }
    final submission = capture();
    final generation = ++_generation;
    _invalidateFeedback();
    _feedbackSessionActive = false;
    _active = submission;
    _hasActive = true;
    _editedSinceCapture = false;
    _successMessage = null;
    _error = null;
    _retryable = false;

    final validator = validate;
    if (validator == null) {
      _issues = const [];
      _process(submission, generation);
      return;
    }

    _phase = SubmissionPipelinePhase.validating;
    _notify();
    _settle<ValidationResult>(
      () => validator(submission),
      generation,
      onValue: (result) {
        switch (result) {
          case ValidationSuccess():
            _issues = const [];
            _process(submission, generation);
          case ValidationFailure(issues: final issues):
            _phase = SubmissionPipelinePhase.editing;
            _outcome = SubmissionPipelineOutcome.validationFailed;
            _issues = List.unmodifiable(issues);
            _feedbackSessionActive = true;
            _notify();
            if (_editedSinceCapture) {
              _requestFeedbackValidation();
            }
        }
      },
      onError: (error, stackTrace) {
        _phase = SubmissionPipelinePhase.editing;
        _outcome = SubmissionPipelineOutcome.validationError;
        _issues = const [];
        _recordError(error, stackTrace, retryable: false);
        _notify();
      },
    );
  }

  void _process(TSubmission submission, int generation) {
    _phase = SubmissionPipelinePhase.processing;
    _notify();
    _settle<String?>(
      () => onSuccess(submission),
      generation,
      onValue: (message) {
        _phase = SubmissionPipelinePhase.editing;
        _outcome = SubmissionPipelineOutcome.succeeded;
        final trimmed = message?.trim();
        _successMessage = trimmed == null || trimmed.isEmpty ? null : message;
        _notify();
      },
      onError: (error, stackTrace) {
        _phase = SubmissionPipelinePhase.editing;
        _outcome = SubmissionPipelineOutcome.processingFailed;
        _recordError(error, stackTrace, retryable: true);
        _notify();
      },
    );
  }

  /// Runs [call], continuing synchronously for synchronous results and
  /// ignoring completions from invalidated generations.
  void _settle<R>(
    FutureOr<R> Function() call,
    int generation, {
    required void Function(R value) onValue,
    required void Function(Object error, StackTrace stackTrace) onError,
  }) {
    bool isCurrent() => !_disposed && generation == _generation;
    final FutureOr<R> result;
    try {
      result = call();
    } catch (error, stackTrace) {
      if (isCurrent()) {
        onError(error, stackTrace);
      }
      return;
    }
    if (result is Future<R>) {
      result.then(
        (value) {
          if (isCurrent()) {
            onValue(value);
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          if (isCurrent()) {
            onError(error, stackTrace);
          }
        },
      );
      return;
    }
    if (isCurrent()) {
      onValue(result);
    }
  }

  void _recordError(
    Object error,
    StackTrace stackTrace, {
    required bool retryable,
  }) {
    _error = SubmissionPipelineError(
      message: _describeError(error),
      error: error,
      stackTrace: stackTrace,
    );
    _retryable = retryable;
  }

  static String _describeError(Object error) => error.toString();

  @override
  void retry() {
    if (!canRetry || !_hasActive) {
      return;
    }
    final generation = ++_generation;
    _error = null;
    _retryable = false;
    _process(_active as TSubmission, generation);
  }

  @override
  void cancel() {
    if (!isBusy) {
      return;
    }
    _generation++;
    _invalidateFeedback();
    _feedbackSessionActive = false;
    _phase = SubmissionPipelinePhase.editing;
    _outcome = SubmissionPipelineOutcome.none;
    _issues = const [];
    _error = null;
    _retryable = false;
    _notify();
    final hook = onCancel;
    if (hook == null) {
      return;
    }
    try {
      final result = hook();
      if (result is Future<void>) {
        result.catchError((Object _) {});
      }
    } catch (_) {
      // Cancellation hooks are best-effort application notifications.
    }
  }

  /// Logically abandons all in-flight work and clears every kind of
  /// pipeline feedback.
  void reset() {
    _generation++;
    _invalidateFeedback();
    _feedbackSessionActive = false;
    _phase = SubmissionPipelinePhase.editing;
    _outcome = SubmissionPipelineOutcome.none;
    _active = null;
    _hasActive = false;
    _issues = const [];
    _error = null;
    _retryable = false;
    _successMessage = null;
    _editedSinceCapture = false;
    _notify();
  }

  void _handleAnswerChange(FormAnswerChange change) {
    if (_disposed) {
      return;
    }
    _editedSinceCapture = true;
    var changed = false;
    if (_successMessage != null) {
      _successMessage = null;
      changed = true;
    }
    if (_error != null && _retryable && !isBusy) {
      changed = true;
    }
    if (!isBusy && _feedbackSessionActive) {
      _requestFeedbackValidation();
    }
    if (changed) {
      _notify();
    }
  }

  void _handleStructureChange() {
    if (_disposed || isBusy || !_feedbackSessionActive || !_hasActive) {
      return;
    }
    if (readCurrent(_active as TSubmission) == null) {
      _abandonFeedback();
    }
  }

  void _abandonFeedback() {
    _invalidateFeedback();
    _feedbackSessionActive = false;
    if (_issues.isNotEmpty || _error != null) {
      _issues = const [];
      _error = null;
      _notify();
    }
  }

  void _requestFeedbackValidation() {
    if (_feedbackInFlight) {
      // Invalidate the in-flight pass so it cannot overwrite feedback for
      // newer answers; one replacement pass runs when it settles.
      _feedbackGeneration++;
      _feedbackPending = true;
      return;
    }
    _runFeedbackValidation();
  }

  void _runFeedbackValidation() {
    if (_disposed || isBusy || !_feedbackSessionActive || !_hasActive) {
      return;
    }
    final validator = feedbackValidator ?? validate;
    if (validator == null) {
      return;
    }
    final submission = readCurrent(_active as TSubmission);
    if (submission == null) {
      _abandonFeedback();
      return;
    }
    final generation = ++_feedbackGeneration;
    bool isCurrent() =>
        !_disposed && generation == _feedbackGeneration && !isBusy;

    void apply(ValidationResult result) {
      _error = null;
      _issues = switch (result) {
        ValidationFailure(issues: final issues) => List.unmodifiable(issues),
        ValidationSuccess() => const [],
      };
      _notify();
    }

    void fail(Object error, StackTrace stackTrace) {
      _recordError(error, stackTrace, retryable: false);
      _notify();
    }

    void finish() {
      _feedbackInFlight = false;
      if (_feedbackPending) {
        _feedbackPending = false;
        _runFeedbackValidation();
      }
    }

    final FutureOr<ValidationResult> result;
    try {
      result = validator(submission);
    } catch (error, stackTrace) {
      if (isCurrent()) {
        fail(error, stackTrace);
      }
      return;
    }
    if (result is Future<ValidationResult>) {
      _feedbackInFlight = true;
      result
          .then(
            (value) {
              if (isCurrent()) {
                apply(value);
              }
            },
            onError: (Object error, StackTrace stackTrace) {
              if (isCurrent()) {
                fail(error, stackTrace);
              }
            },
          )
          .whenComplete(finish);
      return;
    }
    if (isCurrent()) {
      apply(result);
    }
  }

  void dispose() {
    _disposed = true;
    _generation++;
    _invalidateFeedback();
    formController.removeAnswerChangeListener(_handleAnswerChange);
    formController.removeListener(_handleStructureChange);
    _listeners.clear();
  }
}

/// Exposes a form's submission pipeline to descendant feedback surfaces.
class SubmissionPipelineScope extends InheritedComponent {
  const SubmissionPipelineScope({
    super.key,
    required this.pipeline,
    required super.child,
  });

  final SubmissionPipelineView pipeline;

  static SubmissionPipelineView? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedComponentOfExactType<SubmissionPipelineScope>()
        ?.pipeline;
  }

  @override
  bool updateShouldNotify(SubmissionPipelineScope oldComponent) {
    return !identical(pipeline, oldComponent.pipeline);
  }
}
