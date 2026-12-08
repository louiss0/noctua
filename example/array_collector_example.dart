import 'dart:io';

import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';
import 'package:zema/zema.dart';

/// The ambient color themes offered by the example's second CLI argument.
const arrayCollectorColorThemes = <({String name, TuiThemeData data})>[
  (name: 'dark', data: TuiThemeData.dark),
  (name: 'light', data: TuiThemeData.light),
  (name: 'nord', data: TuiThemeData.nord),
  (name: 'dracula', data: TuiThemeData.dracula),
  (name: 'catppuccinMocha', data: TuiThemeData.catppuccinMocha),
  (name: 'gruvboxDark', data: TuiThemeData.gruvboxDark),
];

/// Returns the ambient color theme named [name], or null when [name] does
/// not match one of [arrayCollectorColorThemes].
TuiThemeData? arrayCollectorColorThemeForName(String name) {
  for (final entry in arrayCollectorColorThemes) {
    if (entry.name == name) {
      return entry.data;
    }
  }
  return null;
}

/// One element of the collected array.
final class CatalogEntry {
  const CatalogEntry({required this.name, required this.description});

  final String name;
  final String description;
}

final catalogEntrySchema = z
    .object({
      'name': z.string().trim().min(1, message: 'Name is required.').max(40),
      'description': z
          .string()
          .trim()
          .min(1, message: 'Description is required.')
          .max(200),
    })
    .transform(
      (map) => CatalogEntry(
        name: map['name'] as String,
        description: map['description'] as String,
      ),
    );

/// Builds the array collector example app. The user must submit [count]
/// valid elements before the review screen — the only place offering Exit —
/// appears.
NoctermApp buildArrayCollectorApp({
  int count = 3,
  TuiThemeData colorTheme = TuiThemeData.dark,
}) {
  return NoctermApp(
    title: 'Array collector example',
    theme: colorTheme,
    child: Navigator(home: ArrayCollectorExample(count: count)),
  );
}

Future<void> main(List<String> args) async {
  final count = args.isEmpty ? 3 : int.tryParse(args[0]);
  final colorThemeName = args.length < 2 ? 'dark' : args[1];
  final colorTheme = arrayCollectorColorThemeForName(colorThemeName);

  if (count == null || count < 1 || colorTheme == null) {
    stderr.writeln(
      'Usage: dart run example/array_collector_example.dart '
      '[elementCount] '
      '[dark|light|nord|dracula|catppuccinMocha|gruvboxDark]',
    );
    exitCode = 64;
    return;
  }

  await runApp(buildArrayCollectorApp(count: count, colorTheme: colorTheme));
}

/// Repeatedly mounts a single form until the target array is full.
///
/// Each submission is validated by [catalogEntrySchema]. On failure the
/// [SubmissionWorkflow] keeps the form mounted and [ValidationSummary]
/// offers focus actions so the improper fields can be corrected and
/// resubmitted. On success the element is appended (or, while editing,
/// replaced) and a Continue action remounts a fresh form via a key change.
/// Once the array is complete the workflow is replaced by a review screen
/// that renders every element, offers an Edit action per element, and only
/// then exposes Exit — so the app cannot be left before the array is
/// filled with valid values.
class ArrayCollectorExample extends StatefulComponent {
  const ArrayCollectorExample({super.key, this.count = 3});

  final int count;

  @override
  State<ArrayCollectorExample> createState() => _ArrayCollectorExampleState();
}

class _ArrayCollectorExampleState extends State<ArrayCollectorExample> {
  final _entries = <CatalogEntry>[];
  int? _editingIndex;
  var _newEntryRound = 0;

  /// Distinguishes a fresh element form from an edit form so that remounting
  /// always produces empty or correctly prefilled fields.
  String get _workflowKey => _editingIndex != null
      ? 'edit-$_editingIndex'
      : 'new-$_newEntryRound';

  CatalogEntry? _entryFor(int index) =>
      index < _entries.length ? _entries[index] : null;

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final editing = _editingIndex;
    final complete = _entries.length >= component.count;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Array collector example',
            style: TextStyle(color: theme.primary, fontWeight: FontWeight.bold),
          ),
          Text(
            complete
                ? 'All ${component.count} elements collected.'
                : 'Fill element ${_entries.length + 1} of ${component.count}. '
                      'The app cannot be exited until the array is complete.',
            style: TextStyle(color: theme.outline),
          ),
          const SizedBox(height: 1),
          if (complete && editing == null)
            Expanded(
              child: ArrayReviewScreen(
                entries: _entries,
                onEdit: (index) => setState(() => _editingIndex = index),
              ),
            )
          else
            Expanded(
              child:
                  SubmissionWorkflow<
                    Map<String, Object?>,
                    CatalogEntry,
                    CatalogEntry
                  >(
                    key: ValueKey(_workflowKey),
                    validate: (values) {
                      final result = catalogEntrySchema.safeParse(values);
                      switch (result) {
                        case ZemaSuccess<CatalogEntry>(value: final entry):
                          return ValidationSuccess(entry);
                        case ZemaFailure<CatalogEntry>(errors: final errors):
                          return ValidationFailure([
                            for (final error in errors)
                              ValidationIssue(
                                path: [error.pathString],
                                message: error.message,
                                code: error.code,
                              ),
                          ]);
                      }
                    },
                    operation: (entry) {
                      setState(() {
                        if (editing != null) {
                          _entries[editing] = entry;
                        } else {
                          _entries.add(entry);
                        }
                      });
                      return entry;
                    },
                    statusBuilder:
                        (context, state, workflow, formController) =>
                            ValidationSummary(
                              issues: state.validationIssues,
                              formController: formController,
                              title: editing != null
                                  ? 'Correct element ${editing + 1}:'
                                  : 'Correct element ${_entries.length + 1}:',
                            ),
                    successBuilder: (context, entry, reset) =>
                        _EntrySavedScreen(
                          entry: entry,
                          index: editing ?? _entries.length - 1,
                          remaining:
                              component.count - _entries.length,
                          onContinue: () {
                            setState(() {
                              _editingIndex = null;
                              if (_entries.length < component.count) {
                                _newEntryRound++;
                              }
                            });
                            reset();
                          },
                        ),
                    builder: (submit, formController, isBusy) {
                      final seed = editing != null
                          ? _entryFor(editing)
                          : null;
                      return SingleForm(
                        controller: formController,
                        title: editing != null
                            ? 'Editing element ${editing + 1}'
                            : 'Element ${_entries.length + 1} of '
                                  '${component.count}',
                        structureTheme: SingleFormStructureTheme.cardShell,
                        submitLabel: editing != null
                            ? 'Save element'
                            : 'Store element',
                        onSubmit: submit,
                        children: [
                          TextInput(
                            label: 'name',
                            initialValue: seed?.name ?? '',
                            placeholder: 'e.g. release-checklist',
                            width: 42,
                          ),
                          MultilineTextInput(
                            label: 'description',
                            initialValue: seed?.description ?? '',
                            placeholder: 'What does this element describe?',
                            width: 48,
                            maxLines: 3,
                          ),
                          _PreviewArrayAction(
                            entries: _entries,
                            count: component.count,
                          ),
                        ],
                      );
                    },
                  ),
            ),
        ],
      ),
    );
  }
}

/// Shown after each successful submission. Offers one Continue action that
/// either mounts the next empty element form or — once the array is
/// complete — returns to the review screen. No Exit affordance exists here.
class _EntrySavedScreen extends StatefulComponent {
  const _EntrySavedScreen({
    required this.entry,
    required this.index,
    required this.remaining,
    required this.onContinue,
  });

  final CatalogEntry entry;
  final int index;
  final int remaining;
  final void Function() onContinue;

  @override
  State<_EntrySavedScreen> createState() => _EntrySavedScreenState();
}

class _EntrySavedScreenState extends State<_EntrySavedScreen> {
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
    final done = component.remaining <= 0;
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
                'Stored element ${component.index + 1}: '
                '${component.entry.name} — ${component.entry.description}',
                style: TextStyle(
                  color: theme.primary,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                done
                    ? 'The array is complete. Continue to review it.'
                    : '${component.remaining} element(s) remaining.',
                style: TextStyle(color: theme.outline),
              ),
              const SizedBox(height: 1),
              GestureDetector(
                onTap: component.onContinue,
                child: FormAction(
                  label: done ? 'Review array' : 'Fill next element',
                  primary: true,
                  surface: FormActionSurface.canvas,
                  onActivated: component.onContinue,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A form-trailing action that opens the collected array in a modal dialog.
///
/// Placed inside the `SingleForm` children so it joins the same Tab
/// traversal order as the fields and the Submit action without contributing
/// an answer entry.
class _PreviewArrayAction extends StatelessComponent {
  const _PreviewArrayAction({required this.entries, required this.count});

  final List<CatalogEntry> entries;
  final int count;

  void _showPreview(BuildContext context) {
    Navigator.of(context).showDialog<void>(
      width: 64,
      builder: (context) =>
          _ArrayPreviewDialog(entries: entries, count: count),
    );
  }

  @override
  Component build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showPreview(context),
      child: FormAction(
        label: 'Preview array',
        surface: FormActionSurface.canvas,
        onActivated: () => _showPreview(context),
      ),
    );
  }
}

/// Modal listing the elements collected so far.
///
/// Dismissed by the Close action, by Escape (the `Navigator`'s default
/// `PopBehavior`), or by tapping the barrier.
class _ArrayPreviewDialog extends StatefulComponent {
  const _ArrayPreviewDialog({required this.entries, required this.count});

  final List<CatalogEntry> entries;
  final int count;

  @override
  State<_ArrayPreviewDialog> createState() => _ArrayPreviewDialogState();
}

class _ArrayPreviewDialogState extends State<_ArrayPreviewDialog> {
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
          decoration: BoxDecoration(
            color: theme.surface,
            border: BoxBorder.all(
              color: theme.primary,
              style: BoxBorderStyle.rounded,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Array so far: ${component.entries.length} of '
                '${component.count} elements',
                style: TextStyle(
                  color: theme.primary,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Divider(color: theme.outlineVariant),
              if (component.entries.isEmpty)
                Text(
                  '(no elements submitted yet)',
                  style: TextStyle(color: theme.outline),
                )
              else
                for (var i = 0; i < component.entries.length; i++)
                  Text(
                    '[$i] ${component.entries[i].name} — '
                    '${component.entries[i].description}',
                    style: TextStyle(color: theme.onSurface),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              Divider(color: theme.outlineVariant),
              Text(
                'Escape or Close dismisses.',
                style: TextStyle(color: theme.outline),
              ),
              const SizedBox(height: 1),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: FormAction(
                  label: 'Close',
                  primary: true,
                  surface: FormActionSurface.surface,
                  onActivated: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Renders the completed array and is the only screen exposing Exit.
///
/// Every element gets an Edit action that remounts the form prefilled with
/// that element's values, so entries with improper values can be corrected
/// and resubmitted through the same validation path.
class ArrayReviewScreen extends StatefulComponent {
  const ArrayReviewScreen({
    super.key,
    required this.entries,
    required this.onEdit,
  });

  final List<CatalogEntry> entries;
  final void Function(int index) onEdit;

  @override
  State<ArrayReviewScreen> createState() => _ArrayReviewScreenState();
}

class _ArrayReviewScreenState extends State<ArrayReviewScreen> {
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
                'Submitted array (${component.entries.length} elements):',
                style: TextStyle(
                  color: theme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 1),
              for (var i = 0; i < component.entries.length; i++)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '[$i] name: ${component.entries[i].name} | '
                        'description: ${component.entries[i].description}',
                        style: TextStyle(color: theme.onBackground),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 1),
                    GestureDetector(
                      onTap: () => component.onEdit(i),
                      child: FormAction(
                        label: 'Edit element ${i + 1}',
                        surface: FormActionSurface.canvas,
                        onActivated: () => component.onEdit(i),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 1),
              Text(
                'Edit any element with improper values, or activate Exit.',
                style: TextStyle(color: theme.outline),
              ),
              const SizedBox(height: 1),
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
        ),
      ),
    );
  }
}
