import 'package:nocterm/nocterm.dart';

import '../ascii/ascii_chrome.dart';
import '../ascii/ascii_treatments.dart';
import '../core/form_action.dart';
import '../core/form_controller.dart';
import '../core/form_scope.dart';
import 'submission_pipeline.dart';
import 'validation.dart';

/// A reusable validation issue list that can reveal and focus registered
/// fields.
///
/// ### Basic usage (`issues`)
///
/// ```dart
/// const ValidationSummary(
///   issues: [
///     ValidationIssue(label: 'host', message: 'Required'),
///   ],
/// )
/// ```
///
/// ### Custom heading and context (`title`, `contextLabel`)
///
/// ```dart
/// const ValidationSummary(
///   title: 'Cannot save connection:',
///   contextLabel: 'production database',
///   issues: [
///     ValidationIssue(label: 'port', message: 'Must be numeric'),
///   ],
/// )
/// ```
///
/// ### Explicit controller (`formController`)
///
/// Supply [formController] when the summary is outside the form scope but
/// should still reveal and focus registered fields:
///
/// ```dart
/// ValidationSummary(
///   formController: controller,
///   issues: const [
///     ValidationIssue(label: 'host', message: 'Required'),
///   ],
/// )
/// ```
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

class _PipelineAction extends StatelessComponent {
  const _PipelineAction({
    required this.label,
    required this.onActivated,
    this.primary = false,
  });

  final String label;
  final void Function() onActivated;
  final bool primary;

  @override
  Component build(BuildContext context) {
    return GestureDetector(
      onTap: onActivated,
      child: FormAction(
        label: label,
        primary: primary,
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
        _PipelineAction(label: 'Focus $targetLabel', onActivated: reveal),
      ],
    );
  }
}

/// Where a [SubmissionPipelineFeedback] is mounted.
enum SubmissionFeedbackPlacement {
  /// Near the shell-provided Submit action. Renders nothing while an
  /// opted-in live review hosts the feedback.
  shell,

  /// Inside the single opted-in live review.
  review,
}

/// Renders the nearest form-owned submission pipeline's busy state,
/// cancellation, validation summary, operational error and retry, and
/// success message.
class SubmissionPipelineFeedback extends StatefulComponent {
  const SubmissionPipelineFeedback({
    super.key,
    this.placement = SubmissionFeedbackPlacement.shell,
  });

  final SubmissionFeedbackPlacement placement;

  @override
  State<SubmissionPipelineFeedback> createState() =>
      _SubmissionPipelineFeedbackState();
}

class _SubmissionPipelineFeedbackState
    extends State<SubmissionPipelineFeedback> {
  SubmissionPipelineView? _pipeline;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final pipeline = SubmissionPipelineScope.maybeOf(context);
    if (!identical(pipeline, _pipeline)) {
      _pipeline?.removeListener(_handleChange);
      _pipeline = pipeline;
      _pipeline?.addListener(_handleChange);
    }
  }

  @override
  void dispose() {
    _pipeline?.removeListener(_handleChange);
    super.dispose();
  }

  final _actionFocus = FormActionFocusTracker();
  Object? _renderedSignature;

  Object _signature(SubmissionPipelineView pipeline) => Object.hash(
    pipeline.phase,
    pipeline.outcome,
    pipeline.validationIssues,
    pipeline.operationalError,
    pipeline.canRetry,
    pipeline.successMessage,
    pipeline.hasReviewSurface,
  );

  void _handleChange() {
    if (!mounted) {
      return;
    }
    final pipeline = _pipeline;
    if (pipeline != null) {
      final signature = _signature(pipeline);
      if (signature != _renderedSignature) {
        _renderedSignature = signature;
        // Move focus off feedback actions before they can be removed, so
        // the controller never reassigns focus mid-build.
        var guard = 0;
        while (_actionFocus.hasFocus && guard++ < 32) {
          pipeline.formController.moveFocus(-1);
        }
      }
    }
    setState(() {});
  }

  @override
  Component build(BuildContext context) {
    final pipeline = _pipeline;
    if (pipeline == null || !pipeline.hasFeedback) {
      return const SizedBox.shrink();
    }
    if (component.placement == SubmissionFeedbackPlacement.shell &&
        pipeline.hasReviewSurface) {
      return const SizedBox.shrink();
    }
    final ascii = AsciiChrome.maybeOf(context);
    return FormActionFocusGroup(
      tracker: _actionFocus,
      child: Padding(
        padding: const EdgeInsets.only(top: 1),
        child: ascii == null
            ? _compatibility(context, pipeline)
            : _ascii(ascii, pipeline),
      ),
    );
  }

  String _withContext(String text, String? contextLabel) =>
      contextLabel == null ? text : '$text ($contextLabel)';

  Component _stacked(List<Component> panels) {
    if (panels.length == 1) {
      return panels.single;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < panels.length; index++) ...[
          if (index > 0) const SizedBox(height: 1),
          panels[index],
        ],
      ],
    );
  }

  Component _busyRow(
    TuiThemeData theme,
    SubmissionPipelineView pipeline,
    TextOverflow overflow,
  ) {
    return Row(
      children: [
        Expanded(
          child: Text(
            _withContext(pipeline.statusMessage, pipeline.contextLabel),
            style: TextStyle(
              color: theme.onSurface,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: overflow,
          ),
        ),
        if (pipeline.supportsCancellation) ...[
          const SizedBox(width: 1),
          _PipelineAction(label: 'Cancel', onActivated: pipeline.cancel),
        ],
      ],
    );
  }

  List<Component> _errorLines(
    TuiThemeData theme,
    SubmissionPipelineView pipeline,
    TextOverflow overflow,
  ) {
    final contextLabel = pipeline.contextLabel;
    return [
      Text(
        contextLabel == null
            ? 'Operation failed:'
            : 'Operation failed ($contextLabel):',
        style: TextStyle(color: theme.error, fontWeight: FontWeight.bold),
        maxLines: 1,
        overflow: overflow,
      ),
      Text(
        pipeline.operationalError!.message,
        style: TextStyle(color: theme.onSurface),
        maxLines: 3,
        overflow: overflow,
      ),
    ];
  }

  Component _retry(SubmissionPipelineView pipeline) => _PipelineAction(
    label: 'Retry',
    primary: true,
    onActivated: pipeline.retry,
  );

  Component _summary(SubmissionPipelineView pipeline) => ValidationSummary(
    issues: pipeline.validationIssues,
    formController: pipeline.formController,
    contextLabel: pipeline.contextLabel,
  );

  Component _successText(TuiThemeData theme, String message) => Text(
    message,
    style: TextStyle(color: theme.success, fontWeight: FontWeight.bold),
    maxLines: 3,
    overflow: TextOverflow.ellipsis,
  );

  Component _compatibility(
    BuildContext context,
    SubmissionPipelineView pipeline,
  ) {
    final theme = TuiTheme.of(context);
    Component panel(Color color, Component child) => Container(
      decoration: BoxDecoration(
        color: theme.surface,
        border: BoxBorder.all(color: color),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: child,
    );

    if (pipeline.isBusy) {
      return panel(
        theme.primary,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _busyRow(theme, pipeline, TextOverflow.ellipsis),
            const ProgressBar(indeterminate: true),
          ],
        ),
      );
    }

    final panels = <Component>[
      if (pipeline.operationalError != null)
        panel(
          theme.error,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ..._errorLines(theme, pipeline, TextOverflow.ellipsis),
              if (pipeline.canRetry) ...[
                const SizedBox(height: 1),
                _retry(pipeline),
              ],
            ],
          ),
        ),
      if (pipeline.validationIssues.isNotEmpty) _summary(pipeline),
      if (pipeline.successMessage case final message?)
        panel(theme.success, _successText(theme, message)),
    ];
    return _stacked(panels);
  }

  /// The honest stage line shared by Pipeline Runner and Packet Tracker,
  /// derived from the pipeline's real editing, validating, processing, and
  /// settled outcome. No user-defined stage metadata is invented.
  String _stageLine(
    AsciiChrome ascii,
    SubmissionPipelineView pipeline, {
    required String connector,
  }) {
    const failed = '[!]';
    final skin = ascii.skin;
    final phase = pipeline.phase;
    final outcome = pipeline.isBusy
        ? SubmissionPipelineOutcome.none
        : pipeline.outcome;
    final validationFailed =
        outcome == SubmissionPipelineOutcome.validationFailed ||
        outcome == SubmissionPipelineOutcome.validationError;
    final processingFailed =
        outcome == SubmissionPipelineOutcome.processingFailed;
    final succeeded = outcome == SubmissionPipelineOutcome.succeeded;

    final editMarker =
        phase == SubmissionPipelinePhase.editing &&
            !validationFailed &&
            !processingFailed &&
            !succeeded
        ? skin.stepCurrent
        : skin.stepDone;
    final validateMarker = phase == SubmissionPipelinePhase.validating
        ? skin.stepCurrent
        : validationFailed
        ? failed
        : phase == SubmissionPipelinePhase.processing ||
              succeeded ||
              processingFailed
        ? skin.stepDone
        : skin.stepUpcoming;
    final processMarker = phase == SubmissionPipelinePhase.processing
        ? skin.stepCurrent
        : processingFailed
        ? failed
        : succeeded
        ? skin.stepDone
        : skin.stepUpcoming;
    final doneMarker = succeeded ? skin.stepDone : skin.stepUpcoming;

    return '$editMarker edit$connector$validateMarker validate$connector'
        '$processMarker process$connector$doneMarker done';
  }

  Component _ascii(AsciiChrome ascii, SubmissionPipelineView pipeline) {
    final theme = ascii.theme;
    final usePipeline = ascii.shellTreatmentOwns(
      AsciiShellSurface.submissionPipeline,
    );
    // Ownership of the submission-status surface gates participation; the
    // treatment identity then selects only the presentation vocabulary.
    final ownsStatus = ascii.shellTreatmentOwns(
      AsciiShellSurface.workflowStatus,
    );
    final useMissionControl =
        ownsStatus &&
        ascii.profile.shellTreatment == AsciiShellTreatment.missionControl;
    final usePacketTracker =
        ownsStatus &&
        ascii.profile.shellTreatment == AsciiShellTreatment.packetTracker;
    final stageLine = usePipeline
        ? _stageLine(ascii, pipeline, connector: ' => ')
        : usePacketTracker
        ? _stageLine(ascii, pipeline, connector: ' --> ')
        : null;
    final stageText = stageLine == null
        ? null
        : Text(
            stageLine,
            style: TextStyle(color: theme.onSurface),
            maxLines: 1,
            overflow: TextOverflow.clip,
          );

    Component panel(Color color, String? title, Component child) =>
        ascii.shellFrame(
          color: color,
          backgroundColor: theme.surface,
          padding: const EdgeInsets.symmetric(horizontal: 1),
          expandWidth: true,
          title: title,
          child: child,
        );

    if (pipeline.isBusy) {
      return panel(
        theme.primary,
        usePipeline
            ? 'PIPELINE'
            : useMissionControl
            ? 'MISSION STATUS'
            : usePacketTracker
            ? 'TRANSFER STATUS'
            : null,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _busyRow(theme, pipeline, TextOverflow.clip),
            ?stageText,
            ProgressBar(
              indeterminate: true,
              fillCharacter: ascii.skin.progressFilled,
              emptyCharacter: ascii.skin.progressEmpty,
            ),
          ],
        ),
      );
    }

    final hasError = pipeline.operationalError != null;
    final hasIssues = pipeline.validationIssues.isNotEmpty;
    final successMessage = pipeline.successMessage;
    final panels = <Component>[
      if (hasError)
        panel(
          theme.error,
          usePipeline
              ? 'PIPELINE'
              : useMissionControl
              ? 'MISSION FAULT'
              : usePacketTracker
              ? 'TRANSFER STATUS'
              : null,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ..._errorLines(theme, pipeline, TextOverflow.clip),
              ?stageText,
              if (pipeline.canRetry) ...[
                const SizedBox(height: 1),
                _retry(pipeline),
              ],
            ],
          ),
        )
      else if (hasIssues && stageText != null)
        panel(
          theme.error,
          usePipeline ? 'PIPELINE' : 'TRANSFER STATUS',
          stageText,
        ),
      if (hasIssues) _summary(pipeline),
      if (successMessage != null)
        panel(
          theme.success,
          usePipeline
              ? 'PIPELINE COMPLETE'
              : useMissionControl
              ? 'MISSION COMPLETE'
              : usePacketTracker
              ? 'TRANSFER COMPLETE'
              : null,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [_successText(theme, successMessage), ?stageText],
          ),
        ),
    ];
    return _stacked(panels);
  }
}
