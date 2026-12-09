import 'dart:async';

import 'package:nocterm/nocterm.dart';

import '../ascii/ascii_chrome.dart';
import '../ascii/ascii_treatments.dart';
import '../core/form_action.dart';
import '../core/form_controller.dart';
import '../core/form_scope.dart';
import '../forms/rotating_form.dart';
import 'submission_workflow_controller.dart';

/// Builds a form wired to a [SubmissionWorkflow].
///
/// [submit] triggers validation and any downstream operation. [formController]
/// should be passed to the form so validation summaries can reveal and focus
/// invalid fields. [isBusy] is `true` while validation or an operation is in
/// flight (for example, to pass `rotationEnabled: !isBusy` to `RotatingForm`).
typedef SubmissionWorkflowFormBuilder<TSubmission> = Component Function(
  void Function(TSubmission submission) submit,
  FormController formController,
  bool isBusy,
);

/// Reads the current live equivalent of a previously captured submission.
///
/// Return null when the submission context no longer exists (for example a
/// rotating field set whose answers were destroyed by a committed switch).
typedef SubmissionWorkflowCurrentSubmissionReader<TSubmission> =
    TSubmission? Function(
      FormController formController,
      TSubmission activeSubmission,
    );

/// Builds the terminal view rendered when a [SubmissionWorkflow] succeeds.
typedef SubmissionWorkflowSuccessBuilder<TResult> = Component Function(
  BuildContext context,
  TResult result,
  void Function() reset,
);

/// Builds custom status/error presentation while the form remains mounted.
typedef SubmissionWorkflowStatusBuilder<TSubmission, TValidated, TResult> =
    Component Function(
      BuildContext context,
      SubmissionWorkflowState<TSubmission, TValidated, TResult> state,
      SubmissionWorkflowController<TSubmission, TValidated, TResult> controller,
      FormController formController,
    );

/// A reusable validation issue list that can reveal and focus registered fields.
class ValidationSummary extends StatelessComponent {
  const ValidationSummary({
    super.key,
    required this.issues,
    this.formController,
    this.title = 'Validation issues:',
    this.contextLabel,
  });

  final List<ValidationIssue> issues;
  final FormController? formController;
  final String title;
  final String? contextLabel;

  @override
  Component build(BuildContext context) {
    if (issues.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = TuiTheme.of(context);
    final controller = formController ?? FormScope.maybeOf(context);
    final header = contextLabel == null ? title : '$title ($contextLabel)';

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          header,
          style: TextStyle(color: theme.error, fontWeight: FontWeight.bold),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        for (final issue in issues)
          _ValidationIssueRow(issue: issue, formController: controller),
      ],
    );

    final ascii = AsciiChrome.maybeOf(context);
    if (ascii != null) {
      final isTriageConsole = ascii.shellTreatmentOwns(
        AsciiShellSurface.validationSummary,
      );
      final issueCountTitle = issues.length == 1
          ? '[ 1 ISSUE ]'
          : '[ ${issues.length} ISSUES ]';
      return ascii.shellFrame(
        color: theme.error,
        backgroundColor: theme.surface,
        padding: const EdgeInsets.symmetric(horizontal: 1),
        expandWidth: true,
        title: isTriageConsole ? issueCountTitle : null,
        child: body,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        border: BoxBorder.all(color: theme.error),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: body,
    );
  }
}

class _WorkflowAction extends StatelessComponent {
  const _WorkflowAction({
    required this.label,
    required this.onActivated,
    this.primary = false,
    this.surface = FormActionSurface.surface,
  });

  final String label;
  final void Function() onActivated;
  final bool primary;
  final FormActionSurface surface;

  @override
  Component build(BuildContext context) {
    return GestureDetector(
      onTap: onActivated,
      child: FormAction(
        label: label,
        primary: primary,
        surface: surface,
        onActivated: onActivated,
      ),
    );
  }
}

Component _asciiWorkflowPanel(
  AsciiChrome ascii, {
  required Color color,
  required Component child,
  String? title,
}) {
  return ascii.shellFrame(
    color: color,
    backgroundColor: ascii.theme.surface,
    padding: const EdgeInsets.symmetric(horizontal: 1),
    expandWidth: true,
    title: title,
    child: child,
  );
}

class _ValidationIssueRow extends StatelessComponent {
  const _ValidationIssueRow({
    required this.issue,
    required this.formController,
  });

  final ValidationIssue issue;
  final FormController? formController;

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final targetLabel = issue.resolvedLabel;
    final canReveal =
        targetLabel != null &&
        formController != null &&
        formController!.hasField(targetLabel);
    final location = issue.displayLocation;
    final marker = AsciiChrome.skinOf(context)?.validationMarker ?? '•';
    final text = location.isEmpty
        ? '$marker ${issue.message}'
        : '$marker $location: ${issue.message}';

    if (!canReveal) {
      return Text(
        text,
        style: TextStyle(color: theme.onSurface),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      );
    }

    void reveal() => formController!.revealField(targetLabel);

    return Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: theme.onSurface),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 1),
        _WorkflowAction(label: 'Focus $targetLabel', onActivated: reveal),
      ],
    );
  }
}

/// Compositional terminal UI wrapper that connects any form (`SingleForm`,
/// `PaginatedForm`, or `RotatingForm`) to an application-owned
/// [SubmissionWorkflowController].
class SubmissionWorkflow<TSubmission, TValidated, TResult>
    extends StatefulComponent {
  const SubmissionWorkflow({
    super.key,
    required this.builder,
    this.controller,
    this.formController,
    this.validate,
    this.feedbackValidator,
    this.currentSubmissionReader,
    this.operation,
    this.onCancel,
    this.validatingMessage = 'Validating submission...',
    this.workingMessage = 'Submitting...',
    this.formatError,
    this.submissionLabel,
    this.statusBuilder,
    this.successBuilder,
  }) : assert(
         controller != null || validate != null,
         'Provide either a controller or a validate callback',
       );

  final SubmissionWorkflowFormBuilder<TSubmission> builder;
  final SubmissionWorkflowController<TSubmission, TValidated, TResult>?
  controller;
  final FormController? formController;
  final FutureOr<ValidationResult<TValidated>> Function(TSubmission submission)?
  validate;

  /// Optional cheaper validator used only for post-submit correction
  /// feedback. When omitted, the authoritative [validate] contract is used.
  final FutureOr<ValidationResult<TValidated>> Function(TSubmission submission)?
  feedbackValidator;

  /// Adapter that reads the current live equivalent of the active submission.
  /// Built-in support covers label-keyed maps and [RotatingFormSubmission].
  final SubmissionWorkflowCurrentSubmissionReader<TSubmission>?
  currentSubmissionReader;

  final FutureOr<TResult> Function(TValidated validated)? operation;
  final FutureOr<void> Function()? onCancel;
  final String validatingMessage;
  final String workingMessage;
  final String Function(Object error, StackTrace stackTrace)? formatError;

  /// Optional label identifying the active submission (for example, the
  /// submitted field set name in a `RotatingForm`).
  final String Function(TSubmission submission)? submissionLabel;

  /// Optional custom status/error presentation rendered alongside the mounted
  /// form.
  final SubmissionWorkflowStatusBuilder<TSubmission, TValidated, TResult>?
  statusBuilder;

  /// Optional host-defined success screen. When omitted, a generic completion
  /// view is rendered without displaying raw submission values.
  final SubmissionWorkflowSuccessBuilder<TResult>? successBuilder;

  @override
  State<SubmissionWorkflow<TSubmission, TValidated, TResult>> createState() =>
      _SubmissionWorkflowState<TSubmission, TValidated, TResult>();
}

class _SubmissionWorkflowState<TSubmission, TValidated, TResult>
    extends State<SubmissionWorkflow<TSubmission, TValidated, TResult>> {
  late final SubmissionWorkflowController<TSubmission, TValidated, TResult>
  _controller;
  late final bool _ownsController;
  late final FormController _formController =
      component.formController ?? FormController();
  var _feedbackGeneration = 0;
  var _feedbackInFlight = false;
  var _feedbackPending = false;
  var _feedbackSessionActive = false;
  var _wasBusy = false;

  @override
  void initState() {
    super.initState();
    if (component.controller != null) {
      _controller = component.controller!;
      _ownsController = false;
    } else {
      _controller =
          SubmissionWorkflowController<TSubmission, TValidated, TResult>(
            validate: component.validate!,
            operation: component.operation,
            onCancel: component.onCancel,
            validatingMessage: component.validatingMessage,
            workingMessage: component.workingMessage,
            formatError: component.formatError,
          );
      _ownsController = true;
    }
    _wasBusy = _controller.state.isBusy;
    _feedbackSessionActive =
        _controller.state.isEditing &&
        _controller.state.validationIssues.isNotEmpty &&
        _controller.state.activeSubmission != null;
    _controller.addListener(_handleWorkflowChange);
    _formController.addAnswerChangeListener(_handleAnswerChange);
    _formController.addListener(_handleFormStructureChange);
  }

  @override
  void dispose() {
    _feedbackGeneration++;
    _controller.removeListener(_handleWorkflowChange);
    _formController.removeAnswerChangeListener(_handleAnswerChange);
    _formController.removeListener(_handleFormStructureChange);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  TSubmission? _readCurrentSubmission(TSubmission activeSubmission) {
    final customReader = component.currentSubmissionReader;
    if (customReader != null) {
      return customReader(_formController, activeSubmission);
    }
    final values = _formController.snapshot();
    if (activeSubmission is RotatingFormSubmission) {
      final activeIndex = _formController.activeFieldSetIndex;
      final activeName = _formController.activeFieldSetName;
      if (activeName != null &&
          (activeIndex != activeSubmission.formIndex ||
              activeName != activeSubmission.formName)) {
        return null;
      }
      return RotatingFormSubmission(
        formName: activeSubmission.formName,
        formIndex: activeSubmission.formIndex,
        values: values,
      ) as TSubmission;
    }
    if (activeSubmission is Map<String, Object?>) {
      return values as TSubmission;
    }
    // Custom submission wrappers have no safe live-reading interpretation.
    // Feedback is abandoned unless the host supplies currentSubmissionReader;
    // validating the original fixed object would silently use stale answers.
    return null;
  }

  void _handleAnswerChange(FormAnswerChange change) {
    _controller.noteAnswersEdited();
    final state = _controller.state;
    if (!state.isEditing ||
        !_feedbackSessionActive ||
        state.activeSubmission == null) {
      return;
    }
    _requestFeedbackValidation();
  }

  void _handleFormStructureChange() {
    final state = _controller.state;
    final activeSubmission = state.activeSubmission;
    if (!state.isEditing ||
        !_feedbackSessionActive ||
        activeSubmission == null) {
      return;
    }
    if (_readCurrentSubmission(activeSubmission) == null) {
      _feedbackGeneration++;
      _feedbackPending = false;
      _feedbackSessionActive = false;
      _controller.updateValidationFeedback(const []);
    }
  }

  void _requestFeedbackValidation() {
    if (_feedbackInFlight) {
      // Invalidate the in-flight generation immediately so its completion can
      // never overwrite feedback for newer answers. One replacement pass is
      // coalesced and starts when the current pass settles.
      _feedbackGeneration++;
      _feedbackPending = true;
      return;
    }
    _runFeedbackValidation();
  }

  Future<void> _runFeedbackValidation() async {
    final state = _controller.state;
    final activeSubmission = state.activeSubmission;
    if (!state.isEditing ||
        !_feedbackSessionActive ||
        activeSubmission == null) {
      return;
    }
    final submission = _readCurrentSubmission(activeSubmission);
    if (submission == null) {
      _controller.updateValidationFeedback(const []);
      return;
    }

    final generation = ++_feedbackGeneration;
    _feedbackInFlight = true;
    try {
      final validator =
          component.feedbackValidator ??
          component.validate ??
          _controller.validate;
      final resultOrFuture = validator(submission);
      final result = resultOrFuture is Future<ValidationResult<TValidated>>
          ? await resultOrFuture
          : resultOrFuture;
      if (!mounted || generation != _feedbackGeneration) {
        return;
      }
      switch (result) {
        case ValidationFailure<TValidated>(issues: final issues):
          _controller.updateValidationFeedback(issues);
        case ValidationSuccess<TValidated>():
          _controller.updateValidationFeedback(const []);
      }
    } catch (error, stackTrace) {
      if (mounted && generation == _feedbackGeneration) {
        _controller.recordOperationalError(error, stackTrace);
      }
    } finally {
      _feedbackInFlight = false;
      if (_feedbackPending) {
        _feedbackPending = false;
        _runFeedbackValidation();
      }
    }
  }

  void _handleWorkflowChange() {
    final state = _controller.state;
    final returnedToEditing = _wasBusy && state.isEditing;
    _wasBusy = state.isBusy;
    if (!state.isEditing) {
      _feedbackGeneration++;
      _feedbackPending = false;
      _feedbackSessionActive = false;
    } else if (returnedToEditing) {
      _feedbackSessionActive = state.validationIssues.isNotEmpty;
      if (!_feedbackSessionActive) {
        _feedbackGeneration++;
        _feedbackPending = false;
      }
    }
    if (returnedToEditing &&
        _feedbackSessionActive &&
        _controller.answersEditedSinceSubmission) {
      _requestFeedbackValidation();
    }
    if (mounted) {
      setState(() {});
    }
  }

  String? _contextLabel(
    SubmissionWorkflowState<TSubmission, TValidated, TResult> state,
  ) {
    final submission = state.activeSubmission;
    if (submission == null || component.submissionLabel == null) {
      return null;
    }
    return component.submissionLabel!(submission);
  }

  Component _defaultStatus(
    BuildContext context,
    SubmissionWorkflowState<TSubmission, TValidated, TResult> state,
  ) {
    final theme = TuiTheme.of(context);
    final contextLabel = _contextLabel(state);
    final ascii = AsciiChrome.maybeOf(context);
    if (ascii != null) {
      return _defaultAsciiStatus(ascii, state, contextLabel);
    }

    if (state.isBusy) {
      final baseText =
          state.statusMessage ??
          (state.isValidating ? 'Validating submission...' : 'Submitting...');
      final statusText = contextLabel == null
          ? baseText
          : '$baseText ($contextLabel)';
      return Container(
        decoration: BoxDecoration(
          color: theme.surface,
          border: BoxBorder.all(color: theme.primary),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    statusText,
                    style: TextStyle(
                      color: theme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (_controller.supportsCancellation) ...[
                  const SizedBox(width: 1),
                  _WorkflowAction(
                    label: 'Cancel',
                    onActivated: _controller.cancel,
                  ),
                ],
              ],
            ),
            const ProgressBar(indeterminate: true),
          ],
        ),
      );
    }

    if (state.operationalError != null) {
      final error = state.operationalError!;
      final header = contextLabel == null
          ? 'Operation failed:'
          : 'Operation failed ($contextLabel):';
      final errorSurface = Container(
        decoration: BoxDecoration(
          color: theme.surface,
          border: BoxBorder.all(color: theme.error),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              header,
              style: TextStyle(color: theme.error, fontWeight: FontWeight.bold),
              maxLines: 1,
            ),
            Text(
              error.message,
              style: TextStyle(color: theme.onSurface),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            if (state.canRetry) ...[
              const SizedBox(height: 1),
              _WorkflowAction(
                label: 'Retry',
                primary: true,
                onActivated: _controller.retry,
              ),
            ],
          ],
        ),
      );
      if (state.validationIssues.isEmpty) {
        return errorSurface;
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          errorSurface,
          const SizedBox(height: 1),
          ValidationSummary(
            issues: state.validationIssues,
            formController: _formController,
            contextLabel: contextLabel,
          ),
        ],
      );
    }

    if (state.validationIssues.isNotEmpty) {
      return ValidationSummary(
        issues: state.validationIssues,
        formController: _formController,
        contextLabel: contextLabel,
      );
    }

    return const SizedBox.shrink();
  }

  /// The honest lifecycle stage line shared by Pipeline Runner and Packet
  /// Tracker. The stages are the workflow's real editing/validating/working/
  /// succeeded phases; only the connector vocabulary differs per treatment.
  /// No hop, relay, acknowledgement, or user-defined stage metadata is
  /// invented.
  String _workflowStageLine(
    AsciiChrome ascii,
    SubmissionWorkflowState<TSubmission, TValidated, TResult> state, {
    required String connector,
  }) {
    const failed = '[!]';
    final skin = ascii.skin;
    final hasValidationFailure =
        state.isEditing &&
        state.validatedPayload == null &&
        (state.validationIssues.isNotEmpty || state.operationalError != null);
    final hasOperationFailure =
        state.isEditing &&
        state.operationalError != null &&
        state.validatedPayload != null;

    final editMarker =
        state.isEditing && !hasValidationFailure && !hasOperationFailure
        ? skin.stepCurrent
        : skin.stepDone;
    final validateMarker = state.isValidating
        ? skin.stepCurrent
        : hasValidationFailure
        ? failed
        : state.isWorking || state.isSucceeded || hasOperationFailure
        ? skin.stepDone
        : skin.stepUpcoming;
    final submitMarker = state.isWorking
        ? skin.stepCurrent
        : hasOperationFailure
        ? failed
        : state.isSucceeded
        ? skin.stepDone
        : skin.stepUpcoming;
    final doneMarker = state.isSucceeded ? skin.stepDone : skin.stepUpcoming;

    return '$editMarker edit$connector$validateMarker validate$connector'
        '$submitMarker submit$connector$doneMarker done';
  }

  String _pipelineStageLine(
    AsciiChrome ascii,
    SubmissionWorkflowState<TSubmission, TValidated, TResult> state,
  ) {
    return _workflowStageLine(ascii, state, connector: ' => ');
  }

  String _packetTransferLine(
    AsciiChrome ascii,
    SubmissionWorkflowState<TSubmission, TValidated, TResult> state,
  ) {
    return _workflowStageLine(ascii, state, connector: ' --> ');
  }

  Component _defaultAsciiStatus(
    AsciiChrome ascii,
    SubmissionWorkflowState<TSubmission, TValidated, TResult> state,
    String? contextLabel,
  ) {
    final theme = ascii.theme;
    final usePipeline = ascii.shellTreatmentOwns(
      AsciiShellSurface.submissionPipeline,
    );
    // Ownership of the workflow-status surface gates participation; the
    // treatment identity then selects only the presentation vocabulary. A
    // future treatment that owns workflow status without defining this
    // vocabulary therefore degrades to the neutral rendering honestly.
    final ownsWorkflowStatus = ascii.shellTreatmentOwns(
      AsciiShellSurface.workflowStatus,
    );
    final useMissionControl =
        ownsWorkflowStatus &&
        ascii.profile.shellTreatment == AsciiShellTreatment.missionControl;
    final usePacketTracker =
        ownsWorkflowStatus &&
        ascii.profile.shellTreatment == AsciiShellTreatment.packetTracker;
    final stageLine = usePipeline
        ? _pipelineStageLine(ascii, state)
        : usePacketTracker
        ? _packetTransferLine(ascii, state)
        : null;

    if (state.isBusy) {
      final baseText =
          state.statusMessage ??
          (state.isValidating ? 'Validating submission...' : 'Submitting...');
      final statusText = contextLabel == null
          ? baseText
          : '$baseText ($contextLabel)';
      return _asciiWorkflowPanel(
        ascii,
        color: theme.primary,
        title: usePipeline
            ? 'PIPELINE'
            : useMissionControl
            ? 'MISSION STATUS'
            : usePacketTracker
            ? 'TRANSFER STATUS'
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    statusText,
                    style: TextStyle(
                      color: theme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                  ),
                ),
                if (_controller.supportsCancellation) ...[
                  const SizedBox(width: 1),
                  _WorkflowAction(
                    label: 'Cancel',
                    onActivated: _controller.cancel,
                  ),
                ],
              ],
            ),
            if (stageLine != null)
              Text(
                stageLine,
                style: TextStyle(color: theme.onSurface),
                maxLines: 1,
                overflow: TextOverflow.clip,
              ),
            ProgressBar(
              indeterminate: true,
              fillCharacter: ascii.skin.progressFilled,
              emptyCharacter: ascii.skin.progressEmpty,
            ),
          ],
        ),
      );
    }

    if (state.operationalError != null) {
      final error = state.operationalError!;
      final header = contextLabel == null
          ? 'Operation failed:'
          : 'Operation failed ($contextLabel):';
      final errorSurface = _asciiWorkflowPanel(
        ascii,
        color: theme.error,
        title: usePipeline
            ? 'PIPELINE'
            : useMissionControl
            ? 'MISSION FAULT'
            : usePacketTracker
            ? 'TRANSFER STATUS'
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              header,
              style: TextStyle(color: theme.error, fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.clip,
            ),
            Text(
              error.message,
              style: TextStyle(color: theme.onSurface),
              maxLines: 3,
              overflow: TextOverflow.clip,
            ),
            if (stageLine != null)
              Text(
                stageLine,
                style: TextStyle(color: theme.onSurface),
                maxLines: 1,
                overflow: TextOverflow.clip,
              ),
            if (state.canRetry) ...[
              const SizedBox(height: 1),
              _WorkflowAction(
                label: 'Retry',
                primary: true,
                onActivated: _controller.retry,
              ),
            ],
          ],
        ),
      );
      if (state.validationIssues.isEmpty) {
        return errorSurface;
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          errorSurface,
          const SizedBox(height: 1),
          ValidationSummary(
            issues: state.validationIssues,
            formController: _formController,
            contextLabel: contextLabel,
          ),
        ],
      );
    }

    if (state.validationIssues.isNotEmpty) {
      final summary = ValidationSummary(
        issues: state.validationIssues,
        formController: _formController,
        contextLabel: contextLabel,
      );
      if (stageLine == null) {
        return summary;
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _asciiWorkflowPanel(
            ascii,
            color: theme.error,
            title: usePipeline ? 'PIPELINE' : 'TRANSFER STATUS',
            child: Text(
              stageLine,
              style: TextStyle(color: theme.onSurface),
              maxLines: 1,
              overflow: TextOverflow.clip,
            ),
          ),
          const SizedBox(height: 1),
          summary,
        ],
      );
    }

    return const SizedBox.shrink();
  }

  Component _defaultSuccess(BuildContext context) {
    final theme = TuiTheme.of(context);
    final ascii = AsciiChrome.maybeOf(context);
    if (ascii != null) {
      final usePipeline = ascii.shellTreatmentOwns(
        AsciiShellSurface.submissionPipeline,
      );
      final ownsWorkflowStatus = ascii.shellTreatmentOwns(
        AsciiShellSurface.workflowStatus,
      );
      final useMissionControl =
          ownsWorkflowStatus &&
          ascii.profile.shellTreatment == AsciiShellTreatment.missionControl;
      final usePacketTracker =
          ownsWorkflowStatus &&
          ascii.profile.shellTreatment == AsciiShellTreatment.packetTracker;
      final stageLine = usePipeline
          ? _pipelineStageLine(ascii, _controller.state)
          : usePacketTracker
          ? _packetTransferLine(ascii, _controller.state)
          : null;
      return _asciiWorkflowPanel(
        ascii,
        color: theme.primary,
        title: usePipeline
            ? 'PIPELINE COMPLETE'
            : useMissionControl
            ? 'MISSION COMPLETE'
            : usePacketTracker
            ? 'TRANSFER COMPLETE'
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Submission completed.',
              style: TextStyle(
                color: theme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (stageLine != null)
              Text(
                stageLine,
                style: TextStyle(color: theme.onSurface),
                maxLines: 1,
                overflow: TextOverflow.clip,
              ),
            const SizedBox(height: 1),
            _WorkflowAction(
              label: 'Submit another',
              primary: true,
              onActivated: _controller.reset,
            ),
          ],
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(color: theme.background),
      padding: const EdgeInsets.all(1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Submission completed.',
            style: TextStyle(color: theme.primary, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 1),
          _WorkflowAction(
            label: 'Submit another',
            primary: true,
            surface: FormActionSurface.canvas,
            onActivated: _controller.reset,
          ),
        ],
      ),
    );
  }

  @override
  Component build(BuildContext context) {
    final state = _controller.state;
    if (state.isSucceeded) {
      final result = state.result as TResult;
      if (component.successBuilder != null) {
        return component.successBuilder!(context, result, _controller.reset);
      }
      return _defaultSuccess(context);
    }

    final status = component.statusBuilder != null
        ? component.statusBuilder!(context, state, _controller, _formController)
        : _defaultStatus(context, state);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormScope(controller: _formController, child: status),
        Expanded(
          child: component.builder(
            (submission) => _controller.submit(submission),
            _formController,
            state.isBusy,
          ),
        ),
      ],
    );
  }
}
