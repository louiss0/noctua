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
/// The path is preserved exactly as typed or selected. Browser-generated
/// selections follow the separator style of the picker's starting directory.
/// The field never loads file contents and never silently rewrites the answer;
/// [expectedKind] records the selection kind configured by the consuming application.
///
/// ```dart
/// const FilePathValue(
///   'release/checksums.txt',
///   expectedKind: FileSelectionKind.file,
/// )
/// ```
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

List<String> _deduplicated(Iterable<String> paths) {
  final result = <String>[];
  final seen = <String>{};
  for (final path in paths) {
    if (seen.add(_pathEquivalenceKey(path))) result.add(path);
  }
  return result;
}

final _windowsDriveRoot = RegExp(r'^[A-Za-z]:[\\/]$');

String _trimTrailingDirectorySeparators(String path) {
  var result = path;
  while (result.length > 1 &&
      (result.endsWith('/') || (Platform.isWindows && result.endsWith('\\'))) &&
      !_windowsDriveRoot.hasMatch(result)) {
    result = result.substring(0, result.length - 1);
  }
  return result;
}

String _pathSeparatorFor(String path) {
  if (!Platform.isWindows) return '/';
  return path.contains('/') ? '/' : '\\';
}

String _entryName(String path) {
  final separator = Platform.isWindows ? r'[\\/]' : '/';
  final segments = path
      .split(RegExp(separator))
      .where((part) => part.isNotEmpty);
  return segments.isEmpty ? path : segments.last;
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
  final prefix = absolute ? '/' : '';
  return '$drive$prefix${output.join('/')}';
}

final class _FileBrowser {
  _FileBrowser({
    required String startDirectory,
    required this.selectionKind,
    required this.maxEntries,
  }) : directory = Directory(_trimTrailingDirectorySeparators(startDirectory)) {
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
      entries = loaded.map(_entryInDirectoryPathStyle).toList();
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
    this.directory = Directory(
      _trimTrailingDirectorySeparators(directory.path),
    );
    loadEntries();
  }

  void openParent() {
    final separator = _pathSeparatorFor(directory.path);
    var parent = _trimTrailingDirectorySeparators(directory.parent.path);
    if (Platform.isWindows) {
      parent = separator == '/'
          ? parent.replaceAll('\\', '/')
          : parent.replaceAll('/', '\\');
    }
    directory = Directory(parent);
    loadEntries();
  }

  FileSystemEntity _entryInDirectoryPathStyle(FileSystemEntity entity) {
    final parent = directory.path;
    final separator = _pathSeparatorFor(parent);
    final name = _entryName(entity.path);
    final parentIsRoot = parent == '/' || _windowsDriveRoot.hasMatch(parent);
    final path = parentIsRoot ? '$parent$name' : '$parent$separator$name';
    if (entity is Directory) return Directory(path);
    if (entity is File) return File(path);
    if (entity is Link) return Link(path);
    return entity;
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
  FormFieldHelp get fieldHelp {
    final scope = switch (pickerSelectionKind) {
      FileSelectionKind.file => 'Only files can be selected.',
      FileSelectionKind.directory => 'Only directories can be selected.',
      FileSelectionKind.any => 'Files and directories can be selected.',
    };
    final answer = _isMultipleSelection
        ? ' The answer is the ordered list of selected paths, which is empty '
              'until something is selected.'
        : ' The answer is the selected path, or null until something is '
              'selected.';
    return composeFieldHelp(
      explanation:
          'Browses the filesystem from the starting directory and lists at '
          'most $pickerMaxEntries entries at a time. $scope$answer',
      applicationExplanation: component.explanation,
      keys: const [
        FormKeyHelp(
          key: 'Up/Down',
          description: 'Move through directory entries',
        ),
        FormKeyHelp(
          key: 'Enter',
          description: 'Open a directory or select a file',
        ),
        FormKeyHelp(
          key: 'Space',
          description: 'Select or toggle the highlighted entry',
        ),
        FormKeyHelp(
          key: 'Backspace/Left',
          description: 'Open the parent directory',
        ),
      ],
    );
  }

  bool get _isMultipleSelection;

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
/// const SingleFilePickerField(label: 'manifest');
/// ```
///
/// ### Starting directory (`startDirectory`)
///
/// ```dart
/// const SingleFilePickerField(label: 'manifest', startDirectory: 'lib');
/// ```
///
/// ### Pre-selected path (`initialValue`)
///
/// ```dart
/// const SingleFilePickerField(label: 'manifest', initialValue: 'pubspec.yaml');
/// ```
///
/// ### Restricting selectable entity kinds (`selectionKind`)
///
/// ```dart
/// const SingleFilePickerField(
///   label: 'export folder',
///   selectionKind: FileSelectionKind.directory,
/// );
/// ```
///
/// ### Change notifications (`onChanged`)
///
/// ```dart
/// SingleFilePickerField(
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
/// const SingleFilePickerField(
///   label: 'manifest',
///   maxEntries: 12,
///   width: 64,
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const SingleFilePickerField(label: 'manifest', standaloneFocused: false);
/// ```
class SingleFilePickerField extends StatefulFormField {
  const SingleFilePickerField({
    super.key,
    required super.label,
    super.explanation,
    super.standaloneFocused,
    this.startDirectory = '.',
    this.initialValue,
    this.selectionKind = FileSelectionKind.any,
    this.onChanged,
    this.maxEntries = 7,
    this.width = 52,
  }) : assert(maxEntries > 0);

  /// Directory in which browsing starts.
  ///
  /// Browser-generated selection paths preserve this path's separator style.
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
  State<SingleFilePickerField> createState() => SingleFilePickerFieldState();
}

/// State for [SingleFilePickerField].
class SingleFilePickerFieldState
    extends _FilePickerFieldState<SingleFilePickerField> {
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
  bool get _isMultipleSelection => false;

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

String _displayName(String path) => _entryName(path);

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
/// const MultiFilePickerField(label: 'files to bundle');
/// ```
///
/// ### Starting directory (`startDirectory`)
///
/// ```dart
/// const MultiFilePickerField(
///   label: 'source files',
///   startDirectory: 'lib',
/// );
/// ```
///
/// ### Pre-selected paths (`initialValues`)
///
/// ```dart
/// const MultiFilePickerField(
///   label: 'files to bundle',
///   initialValues: ['README.md', 'LICENSE'],
/// );
/// ```
///
/// ### Restricting selectable entity kinds (`selectionKind`)
///
/// ```dart
/// const MultiFilePickerField(
///   label: 'watch directories',
///   selectionKind: FileSelectionKind.directory,
/// );
/// ```
///
/// ### Change notifications (`onChanged`)
///
/// ```dart
/// MultiFilePickerField(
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
/// const MultiFilePickerField(
///   label: 'files to bundle',
///   maxEntries: 10,
///   width: 64,
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const MultiFilePickerField(
///   label: 'files to bundle',
///   standaloneFocused: false,
/// );
/// ```
class MultiFilePickerField extends StatefulFormField {
  const MultiFilePickerField({
    super.key,
    required super.label,
    super.explanation,
    super.standaloneFocused,
    this.startDirectory = '.',
    this.initialValues = const [],
    this.selectionKind = FileSelectionKind.any,
    this.onChanged,
    this.maxEntries = 7,
    this.width = 52,
  }) : assert(maxEntries > 0);

  /// Directory in which browsing starts.
  ///
  /// Browser-generated selection paths preserve this path's separator style.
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
  State<MultiFilePickerField> createState() => MultiFilePickerFieldState();
}

/// State for [MultiFilePickerField].
class MultiFilePickerFieldState
    extends _FilePickerFieldState<MultiFilePickerField> {
  late List<String> _selectedPaths;

  /// The directory currently being browsed.
  String get currentDirectoryPath => browser.directory.path;

  /// The exact ordered selected path strings, defensively copied.
  List<String> get paths => List.unmodifiable(_selectedPaths);

  /// The current ordered selected answers.
  List<FilePathValue> get value => List<FilePathValue>.unmodifiable(
    _selectedPaths.map(
      (path) => FilePathValue(path, expectedKind: component.selectionKind),
    ),
  );

  @override
  Object? readValue() => value;

  @override
  bool get _isMultipleSelection => true;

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
