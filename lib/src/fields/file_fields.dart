import 'dart:io';

import 'package:nocterm/nocterm.dart';

import '../ascii/ascii_chrome.dart';
import '../ascii/ascii_treatments.dart';
import '../core/field_shell.dart';
import '../core/form_controller.dart';
import '../core/form_field.dart';

/// The kind of filesystem entity a file field is intended to select.
enum FileSelectionKind { file, directory, any }

/// An immutable file path answer.
///
/// The path is preserved exactly as typed or selected. The field never loads
/// file contents and never silently rewrites the answer; [expectedKind] only
/// records the selection kind configured by the consuming application.
final class FilePathValue {
  const FilePathValue(this.path, {this.expectedKind = FileSelectionKind.any});

  /// The exact path string typed or selected by the user.
  final String path;

  /// The filesystem entity kind this path is intended to identify.
  final FileSelectionKind expectedKind;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FilePathValue &&
          other.path == path &&
          other.expectedKind == expectedKind;

  @override
  int get hashCode => Object.hash(path, expectedKind);

  @override
  String toString() => path;
}

/// A standalone state-owning typed file path input.
///
/// Empty text means no path has been answered. Non-empty text is emitted as a
/// [FilePathValue] exactly as typed, including unfinished or malformed input;
/// validation belongs to the consuming application.
///
/// ### Basic usage
///
/// ```dart
/// const FilePathInput(label: 'config file');
/// ```
///
/// ### Pre-filled path (`initialValue`)
///
/// ```dart
/// const FilePathInput(label: 'config file', initialValue: 'noctua.yaml');
/// ```
///
/// ### Expected entity kind (`selectionKind`)
///
/// Records whether the consuming application expects a file, directory, or
/// any filesystem entity on the emitted [FilePathValue]:
///
/// ```dart
/// const FilePathInput(
///   label: 'output directory',
///   selectionKind: FileSelectionKind.directory,
/// );
/// ```
///
/// ### Change notifications (`onChanged`)
///
/// ```dart
/// FilePathInput(
///   label: 'rollback plan',
///   onChanged: (value) => print('Current path: $value'),
/// );
/// ```
///
/// ### Custom editor width (`width`)
///
/// ```dart
/// const FilePathInput(label: 'config file', width: 60);
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const FilePathInput(label: 'config file', standaloneFocused: false);
/// ```
class FilePathInput extends StatefulFormField {
  const FilePathInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    this.initialValue = '',
    this.selectionKind = FileSelectionKind.any,
    this.onChanged,
    this.width = 48,
  });

  /// Initial exact path text. This seeds state rather than controlling it.
  final String initialValue;

  /// The kind of filesystem entity this input is intended to select.
  final FileSelectionKind selectionKind;

  /// Called when the answer changes.
  final ValueChanged<FilePathValue?>? onChanged;

  /// The visible editor width in terminal cells.
  final double width;

  @override
  State<FilePathInput> createState() => FilePathInputState();
}

/// State for [FilePathInput].
class FilePathInputState extends FormFieldState<FilePathInput> {
  late final TextEditingController _controller = TextEditingController(
    text: component.initialValue,
  );

  /// The exact current text.
  String get text => _controller.text;

  /// The current typed answer, or null when the text is empty.
  FilePathValue? get value => text.isEmpty
      ? null
      : FilePathValue(text, expectedKind: component.selectionKind);

  @override
  Object? readValue() => value;

  @override
  String get controlKind => 'file path';

  @override
  List<FormKeyHelp> get keyHelp => const [
    FormKeyHelp(
      key: 'Text editing keys',
      description: 'Type and edit the file path',
    ),
    FormKeyHelp(key: 'Ctrl+U', description: 'Clear the path'),
  ];

  bool _handleEditorKey(KeyboardEvent event) {
    if (!event.matches(LogicalKey.keyU, ctrl: true)) {
      return false;
    }
    _controller.text = '';
    _controller.selection = const TextSelection.collapsed(offset: 0);
    setState(() {});
    return true;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final ascii = AsciiChrome.maybeOf(context);
    final pathExplorer =
        ascii != null &&
        ascii.ownsAnatomy(AsciiComponentAnatomy.typedPathAffordance);

    // Keep the editable cell geometry used by the compatibility decoration:
    // two frame cells plus two padding cells. Moving the frame outside the real
    // TextField in ASCII mode is visual-only and leaves keyboard, selection,
    // mouse hit testing, scrolling, and callback ownership with that TextField.
    final innerEditorWidth = component.width > 4 ? component.width - 4 : 1.0;
    final editor = TextField(
      controller: _controller,
      focused: isFocused,
      width: ascii == null ? component.width : innerEditorWidth,
      placeholder: 'path',
      placeholderStyle: TextStyle(color: theme.outline),
      style: TextStyle(color: theme.onSurface),
      cursorColor: theme.primary,
      selectionColor: theme.selectionColor,
      onKeyEvent: _handleEditorKey,
      onChanged: (_) {
        setState(() {});
        component.onChanged?.call(value);
      },
      decoration: ascii == null
          ? InputDecoration(
              border: BoxBorder.all(color: theme.outlineVariant),
              focusedBorder: BoxBorder.all(
                color: theme.primary,
                style: BoxBorderStyle.bold,
              ),
              fillColor: theme.surface,
              contentPadding: const EdgeInsets.symmetric(horizontal: 1),
            )
          : const InputDecoration(contentPadding: EdgeInsets.zero),
    );

    final framedEditor = ascii == null
        ? editor
        : ascii.controlFrame(
            focused: isFocused,
            width: component.width,
            padding: const EdgeInsets.symmetric(horizontal: 1),
            backgroundColor: theme.surface,
            title: !pathExplorer
                ? null
                : switch (component.selectionKind) {
                    FileSelectionKind.file => 'file path',
                    FileSelectionKind.directory => 'directory path',
                    FileSelectionKind.any => 'path',
                  },
            child: SizedBox(width: innerEditorWidth, height: 1, child: editor),
          );

    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: framedEditor,
    );
  }
}

/// A standalone state-owning typed input for an ordered list of file paths.
///
/// Typing edits a draft. Enter adds a non-empty draft to the ordered answer
/// list and clears the draft. Adding an equivalent path again is ignored;
/// pressing Backspace with an empty draft removes the most recently added
/// path. Paths are preserved exactly as typed and no file contents are read.
///
/// ### Basic usage
///
/// ```dart
/// const MultiFilePathInput(label: 'attachments');
/// ```
///
/// ### Pre-filled paths (`initialValues`)
///
/// ```dart
/// const MultiFilePathInput(
///   label: 'attachments',
///   initialValues: ['README.md', 'CHANGELOG.md'],
/// );
/// ```
///
/// ### Expected entity kind (`selectionKind`)
///
/// ```dart
/// const MultiFilePathInput(
///   label: 'source files',
///   selectionKind: FileSelectionKind.file,
/// );
/// ```
///
/// ### Change notifications (`onChanged`)
///
/// ```dart
/// MultiFilePathInput(
///   label: 'attachments',
///   onChanged: (values) => print('Selected ${values.length} paths'),
/// );
/// ```
///
/// ### Custom editor width (`width`)
///
/// ```dart
/// const MultiFilePathInput(label: 'attachments', width: 64);
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const MultiFilePathInput(label: 'attachments', standaloneFocused: false);
/// ```
class MultiFilePathInput extends StatefulFormField {
  const MultiFilePathInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    this.initialValues = const [],
    this.selectionKind = FileSelectionKind.any,
    this.onChanged,
    this.width = 48,
  });

  /// Initial exact path strings. These seed state rather than controlling it.
  final List<String> initialValues;

  /// The kind of filesystem entity this input is intended to select.
  final FileSelectionKind selectionKind;

  /// Called when the ordered answer list changes.
  final ValueChanged<List<FilePathValue>>? onChanged;

  /// The visible draft editor width in terminal cells.
  final double width;

  @override
  State<MultiFilePathInput> createState() => MultiFilePathInputState();
}

/// State for [MultiFilePathInput].
class MultiFilePathInputState extends FormFieldState<MultiFilePathInput> {
  late final TextEditingController _controller = TextEditingController();
  late final List<String> _paths = _deduplicated(component.initialValues);

  /// The exact current draft text.
  String get draft => _controller.text;

  /// The exact ordered path strings, defensively copied.
  List<String> get paths => List.unmodifiable(_paths);

  /// The current ordered path answers.
  List<FilePathValue> get value => List.unmodifiable(
    _paths.map(
      (path) => FilePathValue(path, expectedKind: component.selectionKind),
    ),
  );

  @override
  Object? readValue() => value;

  @override
  String get controlKind => 'multi file path';

  @override
  List<FormKeyHelp> get keyHelp => const [
    FormKeyHelp(key: 'Text editing keys', description: 'Edit the draft path'),
    FormKeyHelp(key: 'Enter', description: 'Add the draft path'),
    FormKeyHelp(key: 'Ctrl+U', description: 'Clear the draft path'),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _addDraft() {
    final path = _controller.text;
    if (path.isEmpty) return;
    final key = _pathEquivalenceKey(path);
    if (_paths.any((existing) => _pathEquivalenceKey(existing) == key)) {
      _controller.clear();
      return;
    }
    setState(() {
      _paths.add(path);
      _controller.clear();
    });
    component.onChanged?.call(value);
  }

  void _removeLast() {
    if (_paths.isEmpty) return;
    setState(() => _paths.removeLast());
    component.onChanged?.call(value);
  }

  bool _handleEditorKey(KeyboardEvent event) {
    if (event.matches(LogicalKey.keyU, ctrl: true)) {
      _controller.text = '';
      _controller.selection = const TextSelection.collapsed(offset: 0);
      setState(() {});
      return true;
    }
    if (event.logicalKey == LogicalKey.enter) {
      _addDraft();
      return true;
    }
    if (event.logicalKey == LogicalKey.backspace && _controller.text.isEmpty) {
      _removeLast();
      return true;
    }
    return false;
  }

  String _typedPathListPrefix(
    AsciiChrome? ascii,
    bool pathExplorer,
    int index,
  ) {
    final skin = ascii?.skin;
    if (!pathExplorer || skin == null) return '';
    final branch = index == _paths.length - 1
        ? skin.treeLastBranch
        : skin.treeBranch;
    return '$branch ';
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final ascii = AsciiChrome.maybeOf(context);
    final pathExplorer =
        ascii != null &&
        ascii.ownsAnatomy(AsciiComponentAnatomy.typedPathAffordance);
    final innerEditorWidth = component.width > 4 ? component.width - 4 : 1.0;
    final editor = TextField(
      controller: _controller,
      focused: isFocused,
      width: ascii == null ? component.width : innerEditorWidth,
      placeholder: 'path, Enter adds',
      placeholderStyle: TextStyle(color: theme.outline),
      style: TextStyle(color: theme.onSurface),
      cursorColor: theme.primary,
      selectionColor: theme.selectionColor,
      onKeyEvent: _handleEditorKey,
      onChanged: (_) => setState(() {}),
      decoration: ascii == null
          ? InputDecoration(
              border: BoxBorder.all(color: theme.outlineVariant),
              focusedBorder: BoxBorder.all(
                color: theme.primary,
                style: BoxBorderStyle.bold,
              ),
              fillColor: theme.surface,
              contentPadding: const EdgeInsets.symmetric(horizontal: 1),
            )
          : const InputDecoration(contentPadding: EdgeInsets.zero),
    );
    final framedEditor = ascii == null
        ? editor
        : ascii.controlFrame(
            focused: isFocused,
            width: component.width,
            padding: const EdgeInsets.symmetric(horizontal: 1),
            backgroundColor: theme.surface,
            title: pathExplorer ? 'path list' : null,
            child: SizedBox(width: innerEditorWidth, height: 1, child: editor),
          );

    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          framedEditor,
          for (var i = 0; i < _paths.length; i++)
            Text(
              '${_typedPathListPrefix(ascii, pathExplorer, i)}${i + 1}. ${_paths[i]}',
              style: TextStyle(color: theme.onSurface),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          if (_paths.isEmpty)
            Text('no paths selected', style: TextStyle(color: theme.outline)),
        ],
      ),
    );
  }
}

List<String> _deduplicated(Iterable<String> paths) {
  final result = <String>[];
  final seen = <String>{};
  for (final path in paths) {
    if (seen.add(_pathEquivalenceKey(path))) {
      result.add(path);
    }
  }
  return result;
}

String _pathEquivalenceKey(String path) {
  final normalized = path.replaceAll('\\', '/');
  final driveMatch = RegExp(r'^[A-Za-z]:').firstMatch(normalized);
  final drive = driveMatch?.group(0) ?? '';
  final rest = drive.isEmpty ? normalized : normalized.substring(2);
  final absolute = rest.startsWith('/') || normalized.startsWith('/');
  final output = <String>[];
  for (final segment in rest.split('/')) {
    if (segment.isEmpty || segment == '.') continue;
    if (segment == '..') {
      if (output.isNotEmpty && output.last != '..') {
        output.removeLast();
      } else if (!absolute) {
        output.add(segment);
      }
    } else {
      output.add(segment);
    }
  }
  var key =
      drive +
      (absolute ? '/' : '') +
      output.join('/') +
      (output.isEmpty && !absolute && drive.isEmpty ? '.' : '');
  if (key.isEmpty && absolute) key = '/';
  return Platform.isWindows ? key.toLowerCase() : key;
}

/// Shared directory browser state for keyboard file pickers.
///
/// The browser retains the complete sorted listing internally but exposes a
/// bounded visible window. Highlight movement is over the complete listing,
/// so directory entries beyond the first window remain keyboard-reachable without
/// rendering an unbounded directory.
final class _FileBrowser {
  _FileBrowser({
    required String startDirectory,
    required this.selectionKind,
    required this.maxEntries,
  }) : directory = Directory(startDirectory) {
    loadEntries();
  }

  Directory directory;
  final FileSelectionKind selectionKind;
  final int maxEntries;
  List<FileSystemEntity> entries = [];
  var highlightedIndex = 0;
  var _windowStart = 0;
  String? listingError;

  int get windowStart => _windowStart;

  int get windowEndExclusive {
    final end = _windowStart + maxEntries;
    return end > entries.length ? entries.length : end;
  }

  List<FileSystemEntity> get visibleEntries =>
      entries.sublist(_windowStart, windowEndExclusive);

  FileSystemEntity? get highlightedEntry =>
      entries.isEmpty ? null : entries[highlightedIndex];

  void loadEntries() {
    try {
      final loaded = directory.listSync();
      loaded.sort((a, b) {
        final aDirectory = a is Directory;
        final bDirectory = b is Directory;
        if (aDirectory != bDirectory) return aDirectory ? -1 : 1;
        return a.path.toLowerCase().compareTo(b.path.toLowerCase());
      });
      entries = loaded;
      highlightedIndex = 0;
      _windowStart = 0;
      listingError = null;
    } on FileSystemException {
      entries = [];
      highlightedIndex = 0;
      _windowStart = 0;
      listingError = 'cannot list ${directory.path}';
    }
  }

  bool canSelect(FileSystemEntity entity) {
    if (entity is Directory) {
      return selectionKind != FileSelectionKind.file;
    }
    if (entity is File) {
      return selectionKind != FileSelectionKind.directory;
    }
    return selectionKind == FileSelectionKind.any;
  }

  void moveHighlight(int delta) {
    if (entries.isEmpty) return;
    highlightedIndex =
        (highlightedIndex + delta + entries.length) % entries.length;
    _ensureHighlightVisible();
  }

  void openDirectory(Directory directory) {
    this.directory = directory;
    loadEntries();
  }

  void openParent() {
    directory = directory.parent;
    loadEntries();
  }

  void _ensureHighlightVisible() {
    if (highlightedIndex < _windowStart) {
      _windowStart = highlightedIndex;
    } else if (highlightedIndex >= _windowStart + maxEntries) {
      _windowStart = highlightedIndex - maxEntries + 1;
    }
    final maximumStart = entries.length - maxEntries;
    if (maximumStart <= 0) {
      _windowStart = 0;
    } else if (_windowStart > maximumStart) {
      _windowStart = maximumStart;
    }
  }
}

/// Shared keyboard navigation and rendering machinery for file pickers.
abstract class _FilePickerFieldState<C extends StatefulFormField>
    extends FormFieldState<C> {
  late final _FileBrowser browser = _FileBrowser(
    startDirectory: pickerStartDirectory,
    selectionKind: pickerSelectionKind,
    maxEntries: pickerMaxEntries,
  );

  String get pickerStartDirectory;
  FileSelectionKind get pickerSelectionKind;
  int get pickerMaxEntries;
  double get pickerWidth;
  String get pickerInstructions;

  bool pickerIsSelected(FileSystemEntity entity);
  void pickerActivateSpace(FileSystemEntity entity);
  void pickerActivateEnterFile(FileSystemEntity entity);
  List<Component> pickerSelectionSummary(TuiThemeData theme);

  @override
  String get controlKind => pickerSelectionKind == FileSelectionKind.directory
      ? 'directory picker'
      : 'file picker';

  @override
  List<FormKeyHelp> get keyHelp => const [
    FormKeyHelp(key: 'Up/Down', description: 'Move through directory entries'),
    FormKeyHelp(key: 'Enter', description: 'Open a directory or select a file'),
    FormKeyHelp(
      key: 'Space',
      description: 'Select or toggle the highlighted entry',
    ),
    FormKeyHelp(
      key: 'Backspace/Left',
      description: 'Open the parent directory',
    ),
  ];

  bool handlePickerKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.arrowUp ||
        event.logicalKey == LogicalKey.arrowDown) {
      final delta = event.logicalKey == LogicalKey.arrowDown ? 1 : -1;
      setState(() => browser.moveHighlight(delta));
      return true;
    }
    if (event.logicalKey == LogicalKey.backspace ||
        event.logicalKey == LogicalKey.arrowLeft) {
      setState(browser.openParent);
      return true;
    }
    final entity = browser.highlightedEntry;
    if (entity == null) return false;
    if (event.logicalKey == LogicalKey.space) {
      pickerActivateSpace(entity);
      return true;
    }
    if (event.logicalKey == LogicalKey.enter) {
      if (entity is Directory) {
        setState(() => browser.openDirectory(entity));
      } else {
        pickerActivateEnterFile(entity);
      }
      return true;
    }
    return false;
  }

  Component buildPicker(BuildContext context) {
    final theme = TuiTheme.of(context);
    final ascii = AsciiChrome.maybeOf(context);
    final pathExplorer =
        ascii != null &&
        ascii.ownsAnatomy(AsciiComponentAnatomy.filePickerHierarchy);
    final visibleEntries = browser.visibleEntries;
    final instructions = ascii == null
        ? pickerInstructions
        : pickerInstructions.replaceAll('•', '-');
    final innerWidth = pickerWidth > 4 ? pickerWidth - 4 : 1.0;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${pathExplorer ? 'path' : 'dir'}: ${browser.directory.path}',
          style: TextStyle(color: theme.secondary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (browser.listingError != null)
          Text(browser.listingError!, style: TextStyle(color: theme.error)),
        if (browser.entries.isEmpty && browser.listingError == null)
          Text('(no entries)', style: TextStyle(color: theme.outline)),
        // The browser honestly exposes one sorted current-directory listing,
        // not recursive descendants. Path Explorer therefore shapes these
        // sibling rows as branches without inventing an unloaded hierarchy.
        for (var i = 0; i < visibleEntries.length; i++)
          _PickerEntryLine(
            entity: visibleEntries[i],
            highlighted:
                isFocused &&
                browser.windowStart + i == browser.highlightedIndex,
            selectable: browser.canSelect(visibleEntries[i]),
            selected: pickerIsSelected(visibleEntries[i]),
            lastInListing:
                browser.windowStart + i == browser.entries.length - 1,
          ),
        if (browser.entries.length > visibleEntries.length)
          Text(
            'showing ${browser.windowStart + 1}-${browser.windowEndExclusive} of ${browser.entries.length}',
            style: TextStyle(color: theme.outline),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ...pickerSelectionSummary(theme),
        Text(
          instructions,
          style: TextStyle(color: theme.outline),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );

    final panel = ascii == null
        ? Container(
            width: pickerWidth,
            decoration: BoxDecoration(
              color: theme.surface,
              border: BoxBorder.all(
                color: isFocused ? theme.primary : theme.outlineVariant,
                style: isFocused ? BoxBorderStyle.bold : BoxBorderStyle.rounded,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: content,
          )
        : ascii.controlFrame(
            focused: isFocused,
            width: pickerWidth,
            padding: const EdgeInsets.symmetric(horizontal: 1),
            backgroundColor: theme.surface,
            child: SizedBox(width: innerWidth, child: content),
          );

    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: handlePickerKey,
        child: panel,
      ),
    );
  }
}

/// A standalone keyboard-browsable file path picker.
///
/// Enter opens directories and selects files. Space selects the highlighted
/// file or directory when its kind is allowed. Backspace or ArrowLeft moves
/// to the parent directory. The picker lists names only; it never loads file
/// contents.
///
/// ### Basic usage
///
/// ```dart
/// const FilePickerInput(label: 'manifest');
/// ```
///
/// ### Starting directory (`startDirectory`)
///
/// ```dart
/// const FilePickerInput(label: 'manifest', startDirectory: 'lib');
/// ```
///
/// ### Pre-selected path (`initialValue`)
///
/// ```dart
/// const FilePickerInput(label: 'manifest', initialValue: 'pubspec.yaml');
/// ```
///
/// ### Restricting selectable entity kinds (`selectionKind`)
///
/// ```dart
/// const FilePickerInput(
///   label: 'export folder',
///   selectionKind: FileSelectionKind.directory,
/// );
/// ```
///
/// ### Change notifications (`onChanged`)
///
/// ```dart
/// FilePickerInput(
///   label: 'manifest',
///   onChanged: (value) => print('Picked: $value'),
/// );
/// ```
///
/// ### Viewport size (`maxEntries`, `width`)
///
/// [maxEntries] bounds how many directory rows render at once (scrolling as
/// the highlight moves), while [width] sets the picker frame width in cells:
///
/// ```dart
/// const FilePickerInput(
///   label: 'manifest',
///   maxEntries: 12,
///   width: 64,
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const FilePickerInput(label: 'manifest', standaloneFocused: false);
/// ```
class FilePickerInput extends StatefulFormField {
  const FilePickerInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    this.startDirectory = '.',
    this.initialValue,
    this.selectionKind = FileSelectionKind.any,
    this.onChanged,
    this.maxEntries = 7,
    this.width = 52,
  }) : assert(maxEntries > 0);

  /// Directory in which browsing starts.
  final String startDirectory;

  /// Initial exact selected path. This seeds state rather than controlling it.
  final String? initialValue;

  /// The filesystem entity kinds that may be selected.
  final FileSelectionKind selectionKind;

  /// Called when the selection changes.
  final ValueChanged<FilePathValue?>? onChanged;

  /// Maximum directory entries shown for one directory.
  final int maxEntries;

  /// The visible picker width in terminal cells.
  final double width;

  @override
  State<FilePickerInput> createState() => FilePickerInputState();
}

/// State for [FilePickerInput].
class FilePickerInputState extends _FilePickerFieldState<FilePickerInput> {
  String? _selectedPath;

  /// The directory currently being browsed.
  String get currentDirectoryPath => browser.directory.path;

  /// The exact selected path, or null when nothing is selected.
  String? get selectedPath => _selectedPath;

  /// The exact highlighted entry path, or null when the listing is empty.
  String? get highlightedEntryPath => browser.highlightedEntry?.path;

  /// The current selected answer.
  FilePathValue? get value => _selectedPath == null
      ? null
      : FilePathValue(_selectedPath!, expectedKind: component.selectionKind);

  @override
  Object? readValue() => value;

  @override
  void initState() {
    super.initState();
    _selectedPath = component.initialValue;
  }

  @override
  String get pickerStartDirectory => component.startDirectory;

  @override
  FileSelectionKind get pickerSelectionKind => component.selectionKind;

  @override
  int get pickerMaxEntries => component.maxEntries;

  @override
  double get pickerWidth => component.width;

  @override
  String get pickerInstructions =>
      'Enter open/select • Space select • Backspace parent';

  void _select(FileSystemEntity entity) {
    if (!browser.canSelect(entity)) return;
    setState(() => _selectedPath = entity.path);
    component.onChanged?.call(value);
  }

  @override
  void pickerActivateSpace(FileSystemEntity entity) => _select(entity);

  @override
  void pickerActivateEnterFile(FileSystemEntity entity) => _select(entity);

  @override
  bool pickerIsSelected(FileSystemEntity entity) {
    final selected = _selectedPath;
    return selected != null &&
        _pathEquivalenceKey(selected) == _pathEquivalenceKey(entity.path);
  }

  @override
  List<Component> pickerSelectionSummary(TuiThemeData theme) {
    return [
      Text(
        _selectedPath == null ? 'selected: none' : 'selected: $_selectedPath',
        style: TextStyle(color: theme.onSurface),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    ];
  }

  @override
  Component build(BuildContext context) => buildPicker(context);
}

class _PickerEntryLine extends StatelessComponent {
  const _PickerEntryLine({
    required this.entity,
    required this.highlighted,
    required this.selectable,
    required this.lastInListing,
    this.selected = false,
  });

  final FileSystemEntity entity;
  final bool highlighted;
  final bool selectable;
  final bool selected;
  final bool lastInListing;

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final ascii = AsciiChrome.maybeOf(context);
    final directory = entity is Directory;
    final color = !selectable
        ? theme.outline
        : highlighted
        ? theme.primary
        : theme.onSurface;

    final name = _displayName(entity.path);
    final row = ascii == null
        ? '${highlighted ? '>' : ' '} ${selected ? '[x]' : '[ ]'} ${directory ? '/' : ' '} $name'
        : ascii.ownsAnatomy(AsciiComponentAnatomy.filePickerHierarchy)
        ? _pathExplorerRow(ascii, name: name, directory: directory)
        : _skinnedPickerRow(ascii, name: name, directory: directory);

    return Text(
      row,
      style: TextStyle(
        color: color,
        fontWeight: highlighted ? FontWeight.bold : FontWeight.normal,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  String _skinnedPickerRow(
    AsciiChrome ascii, {
    required String name,
    required bool directory,
  }) {
    final focus = highlighted ? ascii.skin.focusMarker : ' ';
    final selection = selected
        ? ascii.skin.checkboxChecked
        : ascii.skin.checkboxUnchecked;
    return '$focus $selection ${directory ? '/' : ' '} $name';
  }

  String _pathExplorerRow(
    AsciiChrome ascii, {
    required String name,
    required bool directory,
  }) {
    final focus = highlighted ? ascii.skin.focusMarker : ' ';
    final branch = lastInListing
        ? ascii.skin.treeLastBranch
        : ascii.skin.treeBranch;
    final selection = selected
        ? ascii.skin.checkboxChecked
        : ascii.skin.checkboxUnchecked;
    final treeName = directory ? '$name/' : name;
    return '$focus $branch $selection $treeName';
  }
}

String _displayName(String path) {
  final normalized = path.replaceAll('\\', '/');
  final segments = normalized.split('/').where((part) => part.isNotEmpty);
  return segments.isEmpty ? normalized : segments.last;
}

/// A standalone keyboard-browsable picker for an ordered list of paths.
///
/// Enter opens directories and adds selectable files. Space toggles the
/// highlighted file or directory when its kind is allowed. Backspace or
/// ArrowLeft moves to the parent directory. Selection order is preserved,
/// equivalent paths are deduplicated, and file contents are never loaded.
///
/// ### Basic usage
///
/// ```dart
/// const MultiFilePickerInput(label: 'files to bundle');
/// ```
///
/// ### Starting directory (`startDirectory`)
///
/// ```dart
/// const MultiFilePickerInput(
///   label: 'source files',
///   startDirectory: 'lib',
/// );
/// ```
///
/// ### Pre-selected paths (`initialValues`)
///
/// ```dart
/// const MultiFilePickerInput(
///   label: 'files to bundle',
///   initialValues: ['README.md', 'LICENSE'],
/// );
/// ```
///
/// ### Restricting selectable entity kinds (`selectionKind`)
///
/// ```dart
/// const MultiFilePickerInput(
///   label: 'watch directories',
///   selectionKind: FileSelectionKind.directory,
/// );
/// ```
///
/// ### Change notifications (`onChanged`)
///
/// ```dart
/// MultiFilePickerInput(
///   label: 'files to bundle',
///   onChanged: (values) => print('Count: ${values.length}'),
/// );
/// ```
///
/// ### Viewport size (`maxEntries`, `width`)
///
/// [maxEntries] controls the visible listing window and [width] controls the
/// picker container width in terminal cells:
///
/// ```dart
/// const MultiFilePickerInput(
///   label: 'files to bundle',
///   maxEntries: 10,
///   width: 64,
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const MultiFilePickerInput(
///   label: 'files to bundle',
///   standaloneFocused: false,
/// );
/// ```
class MultiFilePickerInput extends StatefulFormField {
  const MultiFilePickerInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    this.startDirectory = '.',
    this.initialValues = const [],
    this.selectionKind = FileSelectionKind.any,
    this.onChanged,
    this.maxEntries = 7,
    this.width = 52,
  }) : assert(maxEntries > 0);

  /// Directory in which browsing starts.
  final String startDirectory;

  /// Initial exact selected paths. These seed state rather than controlling it.
  final List<String> initialValues;

  /// The filesystem entity kinds that may be selected.
  final FileSelectionKind selectionKind;

  /// Called when the ordered selection changes.
  final ValueChanged<List<FilePathValue>>? onChanged;

  /// Maximum directory entries shown for one directory.
  final int maxEntries;

  /// The visible picker width in terminal cells.
  final double width;

  @override
  State<MultiFilePickerInput> createState() => MultiFilePickerInputState();
}

/// State for [MultiFilePickerInput].
class MultiFilePickerInputState
    extends _FilePickerFieldState<MultiFilePickerInput> {
  late List<String> _selectedPaths;

  /// The directory currently being browsed.
  String get currentDirectoryPath => browser.directory.path;

  /// The exact ordered selected path strings, defensively copied.
  List<String> get paths => List.unmodifiable(_selectedPaths);

  /// The current ordered selected answers.
  List<FilePathValue> get value => List.unmodifiable(
    _selectedPaths.map(
      (path) => FilePathValue(path, expectedKind: component.selectionKind),
    ),
  );

  @override
  Object? readValue() => value;

  @override
  void initState() {
    super.initState();
    _selectedPaths = _deduplicated(component.initialValues);
  }

  @override
  String get pickerStartDirectory => component.startDirectory;

  @override
  FileSelectionKind get pickerSelectionKind => component.selectionKind;

  @override
  int get pickerMaxEntries => component.maxEntries;

  @override
  double get pickerWidth => component.width;

  @override
  String get pickerInstructions =>
      'Enter open/add • Space toggle • Backspace parent';

  bool _isSelectedPath(String path) {
    final key = _pathEquivalenceKey(path);
    return _selectedPaths.any(
      (selected) => _pathEquivalenceKey(selected) == key,
    );
  }

  @override
  bool pickerIsSelected(FileSystemEntity entity) =>
      _isSelectedPath(entity.path);

  void _add(FileSystemEntity entity) {
    if (!browser.canSelect(entity) || _isSelectedPath(entity.path)) return;
    setState(() => _selectedPaths.add(entity.path));
    component.onChanged?.call(value);
  }

  void _toggle(FileSystemEntity entity) {
    if (!browser.canSelect(entity)) return;
    final key = _pathEquivalenceKey(entity.path);
    final index = _selectedPaths.indexWhere(
      (selected) => _pathEquivalenceKey(selected) == key,
    );
    setState(() {
      if (index == -1) {
        _selectedPaths.add(entity.path);
      } else {
        _selectedPaths.removeAt(index);
      }
    });
    component.onChanged?.call(value);
  }

  @override
  void pickerActivateSpace(FileSystemEntity entity) => _toggle(entity);

  @override
  void pickerActivateEnterFile(FileSystemEntity entity) => _add(entity);

  @override
  List<Component> pickerSelectionSummary(TuiThemeData theme) {
    return [
      Text(
        'selected: ${_selectedPaths.length}',
        style: TextStyle(color: theme.onSurface),
      ),
      for (var i = 0; i < _selectedPaths.length; i++)
        Text(
          '${i + 1}. ${_selectedPaths[i]}',
          style: TextStyle(color: theme.onSurface),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
    ];
  }

  @override
  Component build(BuildContext context) => buildPicker(context);
}
