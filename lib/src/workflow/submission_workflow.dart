import 'dart:async';

import 'package:nocterm/nocterm.dart';

import '../core/form_action.dart';
import '../core/form_controller.dart';
import '../core/form_scope.dart';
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

    return Container(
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
            overflow: TextOverflow.ellipsis,
          ),
          for (final issue in issues)
            _ValidationIssueRow(issue: issue, formController: controller),
        ],
      ),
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
    final text = location.isEmpty
        ? '• ${issue.message}'
        : '• $location: ${issue.message}';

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
        _WorkflowAction(
          label: 'Focus $targetLabel',
          onActivated: reveal,
        ),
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
  final FutureOr<ValidationResult<TValidated>> Function(
    TSubmission submission,
  )?
  validate;
  final FutureOr<TResult> Function(TValidated validated)? operation;
  final FutureOr<void> Function()? onCancel;
  final String validatingMessage;
  final String workingMessage;
  final String Function(Object error, StackTrace stackTrace)? formatError;

  /// Optional label identifying the active submission (for example, the
  /// submitted entry name in a `RotatingForm`).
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

  @override
  void initState() {
    super.initState();
    if (component.controller != null) {
      _controller = component.controller!;
      _ownsController = false;
    } else {
      _controller = SubmissionWorkflowController<TSubmission, TValidated, TResult>(
        validate: component.validate!,
        operation: component.operation,
        onCancel: component.onCancel,
        validatingMessage: component.validatingMessage,
        workingMessage: component.workingMessage,
        formatError: component.formatError,
      );
      _ownsController = true;
    }
    _controller.addListener(_handleWorkflowChange);
  }

  @override
  void dispose() {
    _controller.removeListener(_handleWorkflowChange);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _handleWorkflowChange() {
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
      return Container(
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

  Component _defaultSuccess(BuildContext context) {
    final theme = TuiTheme.of(context);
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
        FormScope(
          controller: _formController,
          child: status,
        ),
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
