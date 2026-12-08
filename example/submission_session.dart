import 'dart:convert';

import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';

/// Builds a form whose submission callback is first intercepted by a
/// [SubmissionSession].
typedef SubmissionFormBuilder<T> = Component Function(
  void Function(T submission) submit,
);

/// Keeps a submitted example session open and renders the emitted values.
///
/// Examples must not write submission output directly to stdout or stderr
/// while the terminal renderer is active. They also cannot print after
/// `shutdownApp()`, because nocterm's stdio backend exits the process before
/// code following `runApp` resumes. This session therefore treats submission
/// as a screen transition: the result stays visible inside the TUI until the
/// user explicitly activates Exit.
class SubmissionSession<T> extends StatefulComponent {
  const SubmissionSession({
    super.key,
    required this.builder,
    required this.titleFor,
    required this.valuesFor,
  });

  final SubmissionFormBuilder<T> builder;
  final String Function(T submission) titleFor;
  final Map<String, Object?> Function(T submission) valuesFor;

  @override
  State<SubmissionSession<T>> createState() => _SubmissionSessionState<T>();
}

class _SubmissionSessionState<T> extends State<SubmissionSession<T>> {
  T? _submission;

  void _submit(T submission) {
    setState(() => _submission = submission);
  }

  @override
  Component build(BuildContext context) {
    final submission = _submission;
    if (submission == null) {
      return component.builder(_submit);
    }

    return SubmissionResultScreen(
      title: component.titleFor(submission),
      values: component.valuesFor(submission),
    );
  }
}

/// A terminal-rendered submission summary with an explicit Exit action.
class SubmissionResultScreen extends StatelessComponent {
  const SubmissionResultScreen({
    super.key,
    required this.title,
    required this.values,
  });

  final String title;
  final Map<String, Object?> values;

  static bool _isSensitiveKey(String key) {
    final normalized = key.toLowerCase();
    return normalized.contains('password') ||
        normalized.contains('passphrase') ||
        normalized.contains('secret') ||
        normalized.contains('token');
  }

  static String entryText(String key, Object? value) {
    final displayValue = _isSensitiveKey(key) ? '••••••••' : valueText(value);
    return '$key: $displayValue';
  }

  static String valueText(Object? value) {
    if (value == null) {
      return 'null';
    }
    if (value is String) {
      return value.isEmpty ? '(empty)' : value;
    }
    try {
      return jsonEncode(value);
    } on Object {
      return value.toString();
    }
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    return Container(
      decoration: BoxDecoration(color: theme.background),
      padding: const EdgeInsets.all(1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(color: theme.primary, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 1),
          for (final entry in values.entries)
            Text(
              entryText(entry.key, entry.value),
              style: TextStyle(color: theme.onBackground),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          const SizedBox(height: 1),
          Text(
            'Review the submitted values, then activate Exit.',
            style: TextStyle(color: theme.outline),
            maxLines: 2,
          ),
          const SizedBox(height: 1),
          FormAction(
            label: 'Exit',
            primary: true,
            surface: FormActionSurface.canvas,
            onActivated: shutdownApp,
          ),
        ],
      ),
    );
  }
}

/// Terminal-rendered workflow completion screen with keyboard- and
/// mouse-reachable Continue and Exit actions.
class ExampleWorkflowSuccess extends StatefulComponent {
  const ExampleWorkflowSuccess({
    super.key,
    required this.title,
    required this.continueLabel,
    required this.onContinue,
  });

  final String title;
  final String continueLabel;
  final void Function() onContinue;

  @override
  State<ExampleWorkflowSuccess> createState() => _ExampleWorkflowSuccessState();
}

class _ExampleWorkflowSuccessState extends State<ExampleWorkflowSuccess> {
  final _controller = FormController();

  bool _handleRootKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.tab) {
      _controller.moveFocus(event.isShiftPressed ? -1 : 1);
      return true;
    }
    return false;
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    return FormScope(
      controller: _controller,
      child: Focusable(
        focused: true,
        onKeyEvent: _handleRootKey,
        child: Container(
          decoration: BoxDecoration(color: theme.background),
          padding: const EdgeInsets.all(1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                component.title,
                style: TextStyle(
                  color: theme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 1),
              Row(
                children: [
                  GestureDetector(
                    onTap: component.onContinue,
                    child: FormAction(
                      label: component.continueLabel,
                      surface: FormActionSurface.canvas,
                      onActivated: component.onContinue,
                    ),
                  ),
                  const SizedBox(width: 2),
                  GestureDetector(
                    onTap: shutdownApp,
                    child: FormAction(
                      label: 'Exit',
                      primary: true,
                      surface: FormActionSurface.canvas,
                      onActivated: shutdownApp,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
