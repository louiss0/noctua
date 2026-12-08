import 'package:nocterm/nocterm.dart';

void main() async {
  await runApp(
    NoctermApp(
      title: 'Paginated State Architecture Prototype',
      theme: TuiThemeData.dark,
      child: const PaginatedStateArchitecturePrototype(),
    ),
  );
}

class FormEntry {
  const FormEntry(this.label, this.readValue);

  final String label;
  final Object? Function() readValue;
}

/// A small prototype boundary between self-owned fields and form aggregation.
///
/// The registry deliberately does not own or edit values. It stores readers
/// supplied by mounted field states and materializes a label-keyed map on demand.
class FormRegistry {
  final _entries = <int, FormEntry>{};
  final _listeners = <void Function()>[];
  var _nextToken = 0;

  int register(String label, Object? Function() readValue) {
    if (_entries.values.any((entry) => entry.label == label)) {
      throw ArgumentError.value(label, 'label', 'Duplicate form field label');
    }
    final token = _nextToken++;
    _entries[token] = FormEntry(label, readValue);
    _notify();
    return token;
  }

  void unregister(int token) {
    if (_entries.remove(token) != null) {
      _notify();
    }
  }

  void addListener(void Function() listener) {
    _listeners.add(listener);
  }

  void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }

  void touch() {
    _notify();
  }

  void _notify() {
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }

  Map<String, Object?> snapshot() {
    final result = <String, Object?>{};
    for (final entry in _entries.values) {
      result[entry.label] = entry.readValue();
    }
    return result;
  }
}

TextStyle _muted(TuiThemeData theme) => TextStyle(color: theme.outline);

BoxBorder _border(TuiThemeData theme, bool focused) => BoxBorder.all(
  color: focused ? theme.primary : theme.outlineVariant,
  style: focused ? BoxBorderStyle.bold : BoxBorderStyle.rounded,
);

Component _label(TuiThemeData theme, String label, bool focused) {
  return Text(
    '${focused ? '>' : ' '} $label',
    style: TextStyle(
      color: focused ? theme.primary : theme.onBackground,
      fontWeight: focused ? FontWeight.bold : FontWeight.normal,
    ),
  );
}

Component _panel(
  TuiThemeData theme,
  bool focused,
  Component child, {
  double? width,
}) {
  return Container(
    width: width,
    decoration: BoxDecoration(
      color: focused ? theme.selectionColor : theme.surface,
      border: _border(theme, focused),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 1),
    child: child,
  );
}

/// A text input that owns its controller and current answer.
///
/// It can be embedded without a registry. When a registry is supplied, the
/// state registers only a read-only accessor under [label].
class SelfOwnedTextInput extends StatefulComponent {
  const SelfOwnedTextInput({
    super.key,
    required this.label,
    required this.focused,
    this.initialValue = '',
    this.placeholder,
    this.registry,
    this.showInternalState = false,
    this.width = 34,
  });

  final String label;
  final bool focused;
  final String initialValue;
  final String? placeholder;
  final FormRegistry? registry;
  final bool showInternalState;
  final double width;

  @override
  State<SelfOwnedTextInput> createState() => _SelfOwnedTextInputState();
}

class _SelfOwnedTextInputState extends State<SelfOwnedTextInput> {
  late final TextEditingController _controller;
  int? _registration;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: component.initialValue);
    _registration = component.registry?.register(
      component.label,
      () => _controller.text,
    );
  }

  @override
  void dispose() {
    if (_registration != null) {
      component.registry?.unregister(_registration!);
    }
    _controller.dispose();
    super.dispose();
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(theme, component.label, component.focused),
        TextField(
          controller: _controller,
          focused: component.focused,
          width: component.width,
          placeholder: component.placeholder,
          placeholderStyle: _muted(theme),
          style: TextStyle(color: theme.onSurface),
          cursorColor: theme.primary,
          selectionColor: theme.selectionColor,
          onChanged: (_) => component.registry?.touch(),
          decoration: InputDecoration(
            border: BoxBorder.all(
              color: theme.outlineVariant,
              style: BoxBorderStyle.rounded,
            ),
            focusedBorder: BoxBorder.all(
              color: theme.primary,
              style: BoxBorderStyle.bold,
            ),
            fillColor: component.focused ? theme.selectionColor : theme.surface,
            contentPadding: const EdgeInsets.symmetric(horizontal: 1),
          ),
        ),
        if (component.showInternalState)
          Text(
            ' internal state: "${_controller.text}"',
            style: _muted(theme),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );
  }
}

/// A numeric stepper whose integer answer belongs to the component state.
class SelfOwnedStepperInput extends StatefulComponent {
  const SelfOwnedStepperInput({
    super.key,
    required this.label,
    required this.focused,
    required this.initialValue,
    this.min = 0,
    this.max = 120,
    this.registry,
  });

  final String label;
  final bool focused;
  final int initialValue;
  final int min;
  final int max;
  final FormRegistry? registry;

  @override
  State<SelfOwnedStepperInput> createState() => _SelfOwnedStepperInputState();
}

class _SelfOwnedStepperInputState extends State<SelfOwnedStepperInput> {
  late int _value = component.initialValue;
  int? _registration;

  @override
  void initState() {
    super.initState();
    _registration = component.registry?.register(component.label, () => _value);
  }

  @override
  void dispose() {
    if (_registration != null) {
      component.registry?.unregister(_registration!);
    }
    super.dispose();
  }

  void _change(int delta) {
    setState(() {
      _value = (_value + delta).clamp(component.min, component.max);
    });
    component.registry?.touch();
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(theme, component.label, component.focused),
        Focusable(
          focused: component.focused,
          onKeyEvent: (event) {
            if (event.logicalKey == LogicalKey.arrowLeft ||
                event.logicalKey == LogicalKey.arrowDown) {
              _change(-1);
              return true;
            }
            if (event.logicalKey == LogicalKey.arrowRight ||
                event.logicalKey == LogicalKey.arrowUp) {
              _change(1);
              return true;
            }
            return false;
          },
          child: _panel(
            theme,
            component.focused,
            Text(
              '< $_value >  arrows adjust',
              style: TextStyle(
                color: component.focused ? theme.onBackground : theme.onSurface,
              ),
            ),
            width: 29,
          ),
        ),
      ],
    );
  }
}

/// A checkbox whose strict boolean answer belongs to the component state.
class SelfOwnedCheckboxInput extends StatefulComponent {
  const SelfOwnedCheckboxInput({
    super.key,
    required this.label,
    required this.focused,
    this.initialValue = false,
    this.registry,
  });

  final String label;
  final bool focused;
  final bool initialValue;
  final FormRegistry? registry;

  @override
  State<SelfOwnedCheckboxInput> createState() => _SelfOwnedCheckboxInputState();
}

class _SelfOwnedCheckboxInputState extends State<SelfOwnedCheckboxInput> {
  late bool _value = component.initialValue;
  int? _registration;

  @override
  void initState() {
    super.initState();
    _registration = component.registry?.register(component.label, () => _value);
  }

  @override
  void dispose() {
    if (_registration != null) {
      component.registry?.unregister(_registration!);
    }
    super.dispose();
  }

  void _toggle() {
    setState(() => _value = !_value);
    component.registry?.touch();
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(theme, component.label, component.focused),
        Focusable(
          focused: component.focused,
          onKeyEvent: (event) {
            if (event.logicalKey == LogicalKey.space ||
                event.logicalKey == LogicalKey.enter) {
              _toggle();
              return true;
            }
            return false;
          },
          child: _panel(
            theme,
            component.focused,
            Text(
              '[${_value ? 'x' : ' '}] ${component.label}  Space toggles',
              style: TextStyle(
                color: component.focused ? theme.onBackground : theme.onSurface,
              ),
            ),
            width: 39,
          ),
        ),
      ],
    );
  }
}

/// A compact nullable choice control. Its answer state and highlight both
/// belong to this component; the form only reads the selected typed value.
class SelfOwnedChoiceInput extends StatefulComponent {
  const SelfOwnedChoiceInput({
    super.key,
    required this.label,
    required this.focused,
    required this.options,
    this.initialValue,
    this.registry,
  });

  final String label;
  final bool focused;
  final List<String> options;
  final String? initialValue;
  final FormRegistry? registry;

  @override
  State<SelfOwnedChoiceInput> createState() => _SelfOwnedChoiceInputState();
}

class _SelfOwnedChoiceInputState extends State<SelfOwnedChoiceInput> {
  late String? _value = component.initialValue;
  var _highlight = 0;
  int? _registration;

  @override
  void initState() {
    super.initState();
    _registration = component.registry?.register(component.label, () => _value);
  }

  @override
  void dispose() {
    if (_registration != null) {
      component.registry?.unregister(_registration!);
    }
    super.dispose();
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(theme, component.label, component.focused),
        Focusable(
          focused: component.focused,
          onKeyEvent: (event) {
            if (event.logicalKey == LogicalKey.arrowLeft ||
                event.logicalKey == LogicalKey.arrowRight) {
              final delta = event.logicalKey == LogicalKey.arrowRight ? 1 : -1;
              setState(() {
                _highlight =
                    (_highlight + delta + component.options.length) %
                    component.options.length;
              });
              return true;
            }
            if (event.logicalKey == LogicalKey.space ||
                event.logicalKey == LogicalKey.enter) {
              setState(() => _value = component.options[_highlight]);
              component.registry?.touch();
              return true;
            }
            if (event.matches(LogicalKey.keyU, ctrl: true)) {
              setState(() => _value = null);
              component.registry?.touch();
              return true;
            }
            return false;
          },
          child: _panel(
            theme,
            component.focused,
            Row(
              children: [
                for (var i = 0; i < component.options.length; i++)
                  Text(
                    '${component.focused && i == _highlight ? '>' : ' '}'
                    '${_value == component.options[i] ? '●' : '○'} '
                    '${component.options[i]} ',
                    style: TextStyle(
                      color: component.focused && i == _highlight
                          ? theme.onPrimary
                          : theme.onSurface,
                      backgroundColor: component.focused && i == _highlight
                          ? theme.primary
                          : null,
                    ),
                  ),
              ],
            ),
            width: 34,
          ),
        ),
      ],
    );
  }
}

class PaginatedStateArchitecturePrototype extends StatefulComponent {
  const PaginatedStateArchitecturePrototype({super.key});

  @override
  State<PaginatedStateArchitecturePrototype> createState() =>
      _PaginatedStateArchitecturePrototypeState();
}

class _PaginatedStateArchitecturePrototypeState
    extends State<PaginatedStateArchitecturePrototype> {
  static const _pageTitles = ['Identity', 'Contact', 'Preferences'];
  static const _pageFields = [
    ['fullName', 'age'],
    ['email', 'marketingOptIn'],
    ['role', 'notifications', 'notes'],
  ];

  final _registry = FormRegistry();
  var _pageIndex = 0;
  var _focus = 'fullName';
  Map<String, Object?>? _submittedSnapshot;
  var _status =
      'Edit fields, move field sets, and watch the live label-keyed map.';

  @override
  void initState() {
    super.initState();
    _registry.addListener(_refresh);
  }

  @override
  void dispose() {
    _registry.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) {
      setState(() {});
    }
  }

  List<String> get _focusOrder => [
    ..._pageFields[_pageIndex],
    if (_pageIndex > 0) 'previousPage',
    'nextPage',
    'standaloneNote',
  ];

  void _moveFocus(int delta) {
    final order = _focusOrder;
    final current = order.indexOf(_focus);
    final next = current < 0
        ? 0
        : (current + delta + order.length) % order.length;
    setState(() => _focus = order[next]);
  }

  bool _rootKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.tab) {
      _moveFocus(event.isShiftPressed ? -1 : 1);
      return true;
    }
    if (event.matches(LogicalKey.keyQ, ctrl: true)) {
      shutdownApp();
      return true;
    }
    return false;
  }

  void _changePage(int delta) {
    setState(() {
      _pageIndex = (_pageIndex + delta).clamp(0, _pageTitles.length - 1);
      _focus = _pageFields[_pageIndex].first;
      _status = 'Page ${_pageIndex + 1}: ${_pageTitles[_pageIndex]}';
    });
  }

  void _activateNext() {
    if (_pageIndex == _pageTitles.length - 1) {
      setState(() {
        _submittedSnapshot = _registry.snapshot();
        _status = 'Submitted snapshot captured from registered field readers.';
      });
    } else {
      _changePage(1);
    }
  }

  bool _focused(String id) => _focus == id;

  @override
  Component build(BuildContext context) {
    return TuiTheme(
      data: TuiThemeData.dark,
      child: Builder(
        builder: (context) {
          final theme = TuiTheme.of(context);
          return Focusable(
            focused: true,
            onKeyEvent: _rootKey,
            child: Container(
              decoration: BoxDecoration(color: theme.background),
              padding: const EdgeInsets.all(1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'STATE-OWNED PAGINATED FORM PROTOTYPE',
                    style: TextStyle(
                      color: theme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Tab focus • Ctrl+Q quit • fields own state; form reads labels into a map',
                    style: _muted(theme),
                  ),
                  const SizedBox(height: 1),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 46, child: _formPanel(theme)),
                      const SizedBox(width: 1),
                      Expanded(child: _sidePanel(theme)),
                    ],
                  ),
                  const SizedBox(height: 1),
                  Text(_status, style: TextStyle(color: theme.warning)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Component _formPanel(TuiThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        border: BoxBorder.all(color: theme.outlineVariant),
        title: BorderTitle(
          text: 'Paginated form',
          style: TextStyle(color: theme.primary),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Step ${_pageIndex + 1}/${_pageTitles.length}: ${_pageTitles[_pageIndex]}',
            style: TextStyle(
              color: theme.secondary,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            '[${List.generate(_pageTitles.length, (i) => i == _pageIndex ? '#' : '-').join()}]',
            style: TextStyle(color: theme.primary),
          ),
          for (var i = 0; i < _pageTitles.length; i++)
            _keptAlivePage(i, _pageContent(i)),
          Row(
            children: [
              if (_pageIndex > 0) ...[
                _action(
                  theme,
                  'previousPage',
                  '< Previous',
                  () => _changePage(-1),
                ),
                const SizedBox(width: 1),
              ],
              _action(
                theme,
                'nextPage',
                _pageIndex == _pageTitles.length - 1 ? 'Submit' : 'Next >',
                _activateNext,
                primary: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Component _keptAlivePage(int index, Component child) {
    final active = index == _pageIndex;
    return SizedBox(
      width: active ? null : 0,
      height: active ? null : 0,
      child: ClipRect(child: child),
    );
  }

  Component _pageContent(int index) {
    return switch (index) {
      0 => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelfOwnedTextInput(
            key: const ValueKey('fullName'),
            label: 'fullName',
            focused: _focused('fullName'),
            placeholder: 'type a name',
            registry: _registry,
          ),
          SelfOwnedStepperInput(
            key: const ValueKey('age'),
            label: 'age',
            focused: _focused('age'),
            initialValue: 18,
            registry: _registry,
          ),
        ],
      ),
      1 => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelfOwnedTextInput(
            key: const ValueKey('email'),
            label: 'email',
            focused: _focused('email'),
            placeholder: 'name@example.com',
            registry: _registry,
          ),
          SelfOwnedCheckboxInput(
            key: const ValueKey('marketingOptIn'),
            label: 'marketingOptIn',
            focused: _focused('marketingOptIn'),
            registry: _registry,
          ),
        ],
      ),
      _ => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelfOwnedChoiceInput(
            key: const ValueKey('role'),
            label: 'role',
            focused: _focused('role'),
            options: const ['dev', 'design', 'ops'],
            registry: _registry,
          ),
          SelfOwnedCheckboxInput(
            key: const ValueKey('notifications'),
            label: 'notifications',
            focused: _focused('notifications'),
            initialValue: true,
            registry: _registry,
          ),
          SelfOwnedTextInput(
            key: const ValueKey('notes'),
            label: 'notes',
            focused: _focused('notes'),
            placeholder: 'optional notes',
            registry: _registry,
          ),
        ],
      ),
    };
  }

  Component _action(
    TuiThemeData theme,
    String id,
    String label,
    void Function() activate, {
    bool primary = false,
  }) {
    final focused = _focused(id);
    return Focusable(
      focused: focused,
      onKeyEvent: (event) {
        if (event.logicalKey == LogicalKey.enter ||
            event.logicalKey == LogicalKey.space) {
          activate();
          return true;
        }
        return false;
      },
      child: Container(
        decoration: BoxDecoration(
          color: focused ? theme.selectionColor : theme.surface,
          border: _border(theme, focused),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 1),
        child: Text(
          '${focused ? '>' : ' '} $label ',
          style: TextStyle(
            color: primary || focused ? theme.primary : theme.onSurface,
            fontWeight: primary || focused
                ? FontWeight.bold
                : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Component _sidePanel(TuiThemeData theme) {
    final live = _registry.snapshot();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: theme.surface,
            border: BoxBorder.all(color: theme.outlineVariant),
            title: BorderTitle(
              text: 'Standalone component',
              style: TextStyle(color: theme.primary),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelfOwnedTextInput(
                key: const ValueKey('standaloneNote'),
                label: 'standaloneNote',
                focused: _focused('standaloneNote'),
                initialValue: 'outside the form',
                showInternalState: true,
                width: 26,
              ),
              Text(
                ' No registry: the form cannot read this value.',
                style: _muted(theme),
              ),
            ],
          ),
        ),
        const SizedBox(height: 1),
        Container(
          decoration: BoxDecoration(
            color: theme.surface,
            border: BoxBorder.all(color: theme.outlineVariant),
            title: BorderTitle(
              text: 'Live form map',
              style: TextStyle(color: theme.primary),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final entry in live.entries)
                Text(
                  '${entry.key} = ${_compactValue(entry.value)}',
                  style: TextStyle(color: theme.onSurface),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              if (_submittedSnapshot != null) ...[
                Divider(),
                Text(
                  'Submitted snapshot',
                  style: TextStyle(
                    color: theme.secondary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                for (final entry in _submittedSnapshot!.entries)
                  Text(
                    '${entry.key} = ${_compactValue(entry.value)}',
                    style: _muted(theme),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  String _compactValue(Object? value) {
    if (value == null) return 'null';
    final text = value is String ? '"$value"' : '$value';
    return text.length <= 18 ? text : '${text.substring(0, 15)}...';
  }
}
