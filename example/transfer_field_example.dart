import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:noctua/themes.dart';

import 'submission_session.dart';

/// Demonstrates inline and modal transfer editing in one form.
///
/// The inline field is useful for a small bounded editor. The modal field
/// stays compact while closed and uses the form's allocated region for batch
/// editing while open.
Future<void> main() async {
  await runApp(
    const NoctermApp(
      title: 'Transfer field example',
      theme: tokyoNight,
      child: _Example(),
    ),
  );
}

class _Example extends StatelessComponent {
  const _Example();

  @override
  Component build(BuildContext context) {
    return SubmissionSession<Map<String, Object?>>(
      titleFor: (_) => 'Access plan saved',
      valuesFor: (values) => values,
      builder: (submit) => SingleForm(
        title: 'Project access',
        submitLabel: 'Save access',
        structureTheme: SingleFormStructureTheme.cardShell,
        width: SingleFormWidth.wide,
        validate: (values) {
          final access = values['project access'] as Map?;
          final assigned =
              access?.values.any((items) => items.isNotEmpty) ?? false;
          if (!assigned) {
            return const ValidationFailure([
              ValidationIssue(
                label: 'project access',
                message: 'Transfer at least one access level.',
              ),
            ]);
          }
          return const ValidationSuccess();
        },
        onSuccess: submit,
        children: [
          const FormNote(
            'Space marks rows, Enter transfers them, rows can be dragged across '
            'panes, and Ctrl+U resets the answer. The modal editor commits with D and cancels with Escape.',
            maxLines: 2,
          ),
          TransferField<String>(
            label: 'project access',
            maxSelections: 4,
            lists: const {
              'Unassigned': [
                TransferOption(value: 'read', label: 'Read repositories'),
                TransferOption(value: 'write', label: 'Write repositories'),
                TransferOption(value: 'issues', label: 'Manage issues'),
                TransferOption(value: 'releases', label: 'Publish releases'),
              ],
              'Core team': [
                TransferOption(
                  value: 'billing',
                  label: 'Billing administration',
                  description: 'Locked for this role',
                  transferable: false,
                ),
              ],
              'Operations': [],
            },
          ),
          TransferField<String>.modal(
            label: 'deployment targets',
            lists: const {
              'Candidates': [
                TransferOption(value: 'canary', label: 'Canary'),
                TransferOption(value: 'production', label: 'Production'),
                TransferOption(
                  value: 'rollback',
                  label: 'Rollback environment',
                ),
              ],
              'Approved': [TransferOption(value: 'staging', label: 'Staging')],
              'Rejected': [],
            },
          ),
        ],
      ),
    );
  }
}
