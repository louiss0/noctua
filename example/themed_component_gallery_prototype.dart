import 'dart:io';

import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart' show YesNo;

void main() async {
  await runApp(
    NoctermApp(
      title: 'Themed Component Gallery Prototype',
      theme: TuiThemeData.dark,
      child: const ThemedComponentGalleryPrototype(),
    ),
  );
}

enum FocusPresentation { borderOnly, filledRow, emphasisText, combined }

enum GalleryPage { text, choice, numericDateTime, fileColor, statesActions }

class GalleryOption {
  const GalleryOption(
    this.value,
    this.label, {
    this.description,
    this.disabled = false,
  });

  final String value;
  final String label;
  final String? description;
  final bool disabled;
}

class SegmentedDraft {
  SegmentedDraft(this.widths, this.values, this.minimums, this.maximums);

  final List<int> widths;
  final List<String> values;
  final List<int> minimums;
  final List<int> maximums;
  int index = 0;
}

class ColorSwatch {
  const ColorSwatch(this.name, this.hex, this.r, this.g, this.b);

  final String name;
  final String hex;
  final int r;
  final int g;
  final int b;

  Color get color => Color((r << 16) + (g << 8) + b);
}

class ThemedComponentGalleryPrototype extends StatefulComponent {
  const ThemedComponentGalleryPrototype({super.key});

  @override
  State<ThemedComponentGalleryPrototype> createState() =>
      _ThemedComponentGalleryPrototypeState();
}

class _ThemedComponentGalleryPrototypeState
    extends State<ThemedComponentGalleryPrototype> {
  static const _themes = <({String name, TuiThemeData data})>[
    (name: 'Dark', data: TuiThemeData.dark),
    (name: 'Light', data: TuiThemeData.light),
    (name: 'Nord', data: TuiThemeData.nord),
    (name: 'Dracula', data: TuiThemeData.dracula),
    (name: 'Catppuccin', data: TuiThemeData.catppuccinMocha),
    (name: 'Gruvbox', data: TuiThemeData.gruvboxDark),
  ];

  static const _focusNames = <FocusPresentation, String>{
    FocusPresentation.borderOnly: 'Border',
    FocusPresentation.filledRow: 'Fill',
    FocusPresentation.emphasisText: 'Emphasis',
    FocusPresentation.combined: 'Combined',
  };

  static const _pageTitles = <GalleryPage, String>{
    GalleryPage.text: 'Text/contact/credentials',
    GalleryPage.choice: 'Choice/boolean',
    GalleryPage.numericDateTime: 'Numeric/date/time',
    GalleryPage.fileColor: 'File/color',
    GalleryPage.statesActions: 'States/actions',
  };

  static const _contactOptions = [
    GalleryOption('email', 'Email', description: 'Fastest response'),
    GalleryOption('phone', 'Phone', description: 'Business hours'),
    GalleryOption('letter', 'Letter', disabled: true),
  ];

  static const _topicOptions = [
    GalleryOption('forms', 'Forms'),
    GalleryOption('validation', 'Validation'),
    GalleryOption('theming', 'Theming'),
    GalleryOption('files', 'File picking'),
  ];

  static const _swatches = [
    ColorSwatch('red', '#ff0000', 255, 0, 0),
    ColorSwatch('orange', '#ff8000', 255, 128, 0),
    ColorSwatch('yellow', '#ffff00', 255, 255, 0),
    ColorSwatch('green', '#008000', 0, 128, 0),
    ColorSwatch('cyan', '#00ffff', 0, 255, 255),
    ColorSwatch('blue', '#0000ff', 0, 0, 255),
    ColorSwatch('purple', '#800080', 128, 0, 128),
    ColorSwatch('magenta', '#ff00ff', 255, 0, 255),
    ColorSwatch('white', '#ffffff', 255, 255, 255),
    ColorSwatch('gray', '#808080', 128, 128, 128),
    ColorSwatch('black', '#000000', 0, 0, 0),
    ColorSwatch('rebecca', '#663399', 102, 51, 153),
  ];

  int _themeIndex = 0;
  FocusPresentation _focusPresentation = FocusPresentation.combined;
  int _pageIndex = 0;
  String _focus = 'theme';
  final _scrollController = ScrollController();

  final _name = TextEditingController(text: 'Ada Lovelace');
  final _feedback = TextEditingController(text: 'Multiline feedback');
  final _search = TextEditingController();
  final _email = TextEditingController(text: 'ada@example.com');
  final _url = TextEditingController(text: 'https://example.com');
  final _phone = TextEditingController(text: '+15551234567');
  final _password = TextEditingController(text: 'correct horse');
  final _suggestion = TextEditingController();
  bool _passwordVisible = false;
  int _suggestionIndex = 0;
  bool _suggestionActive = false;

  String? _radioAnswer;
  int _radioIndex = 0;
  String? _selectAnswer;
  bool _selectOpen = false;
  int _selectIndex = 0;
  List<String>? _checkboxAnswer;
  int _checkboxIndex = 0;
  List<String>? _multiAnswer;
  List<String> _multiTemp = [];
  bool _multiOpen = false;
  int _multiIndex = 0;
  bool _standalone = false;
  bool _switchValue = false;
  YesNo? _confirm;
  YesNo _confirmHighlight = YesNo.yes;

  final _integer = TextEditingController(text: '3');
  final _decimal = TextEditingController(text: '0.3');
  int _intRange = 30;
  double _decimalRange = 2.5;

  final _date = SegmentedDraft(
    [4, 2, 2],
    ['2026', '06', '01'],
    [0, 1, 1],
    [9999, 12, 31],
  );
  final _month = SegmentedDraft([4, 2], ['2026', '06'], [0, 1], [9999, 12]);
  final _week = SegmentedDraft([4, 2], ['2026', '01'], [0, 1], [9999, 53]);
  final _time = SegmentedDraft([2, 2], ['09', '15'], [0, 0], [23, 59]);
  final _dateTime = SegmentedDraft(
    [4, 2, 2, 2, 2],
    ['2026', '06', '01', '09', '15'],
    [0, 1, 1, 0, 0],
    [9999, 12, 31, 23, 59],
  );

  final _filePath = TextEditingController(text: 'README.md');
  Directory _pickerDirectory = Directory.current;
  List<FileSystemEntity> _pickerEntries = [];
  int _pickerIndex = 0;
  String _fileStatus = 'Picker ready.';

  final _colorText = TextEditingController(text: '#663399');
  int _colorIndex = 11;

  final _readOnlyValue = TextEditingController(text: 'Locked but submittable');
  bool _confirmingReset = false;
  String _status = 'Ready.';
  bool _statusIsError = false;

  @override
  void initState() {
    super.initState();
    _loadPickerEntries();
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _feedback,
      _search,
      _email,
      _url,
      _phone,
      _password,
      _suggestion,
      _integer,
      _decimal,
      _filePath,
      _colorText,
      _readOnlyValue,
    ]) {
      controller.dispose();
    }
    _scrollController.dispose();
    super.dispose();
  }

  GalleryPage get _page => GalleryPage.values[_pageIndex];
  TuiThemeData get _theme => _themes[_themeIndex].data;

  List<String> get _pageFieldIds => switch (_page) {
    GalleryPage.text => [
      'name',
      'feedback',
      'search',
      'email',
      'url',
      'phone',
      'password',
      'passwordReveal',
      'suggestion',
    ],
    GalleryPage.choice => [
      'radio',
      'select',
      'checkboxGroup',
      'multiSelect',
      'standalone',
      'switch',
      'confirm',
    ],
    GalleryPage.numericDateTime => [
      'integer',
      'decimal',
      'intRange',
      'decimalRange',
      'date',
      'month',
      'week',
      'time',
      'dateTime',
    ],
    GalleryPage.fileColor => [
      'fileText',
      'filePicker',
      'colorText',
      'colorPalette',
    ],
    GalleryPage.statesActions => ['readOnly', 'validate', 'reset', 'cancel'],
  };

  List<String> get _focusOrder => _confirmingReset
      ? ['modalCancel', 'modalConfirm']
      : ['theme', 'focusStyle', 'previousPage', 'nextPage', ..._pageFieldIds];

  void _loadPickerEntries() {
    try {
      final entries = _pickerDirectory.listSync();
      entries.sort((a, b) {
        final aDir = a is Directory;
        final bDir = b is Directory;
        if (aDir != bDir) return aDir ? -1 : 1;
        return a.path.toLowerCase().compareTo(b.path.toLowerCase());
      });
      _pickerEntries = entries.take(7).toList();
      _pickerIndex = 0;
      _fileStatus = 'Listing ${_pickerDirectory.path}';
    } catch (_) {
      _pickerEntries = [];
      _fileStatus = 'Cannot list ${_pickerDirectory.path}';
    }
  }

  void _moveFocus(int delta) {
    final order = _focusOrder;
    final current = order.indexOf(_focus);
    final next = (current + delta + order.length) % order.length;
    final leaving = _focus;
    if (leaving == 'multiSelect' && _multiOpen) {
      _multiOpen = false;
      _multiTemp = List.of(_multiAnswer ?? const []);
    }
    if (leaving == 'select') {
      _selectOpen = false;
    }
    setState(() => _focus = order[next]);
  }

  void _cyclePage(int delta) {
    setState(() {
      _pageIndex =
          (_pageIndex + delta + GalleryPage.values.length) %
          GalleryPage.values.length;
      _focus = 'theme';
      _scrollController.jumpTo(0);
      _status = 'Page: ${_pageTitles[_page]}';
    });
  }

  bool _rootKey(KeyboardEvent event) {
    if (_confirmingReset) {
      if (event.logicalKey == LogicalKey.escape) {
        setState(() {
          _confirmingReset = false;
          _focus = 'reset';
          _status = 'Reset canceled.';
        });
        return true;
      }
      if (event.logicalKey == LogicalKey.tab) {
        _moveFocus(event.isShiftPressed ? -1 : 1);
      }
      return true;
    }
    if (event.logicalKey == LogicalKey.tab) {
      _moveFocus(event.isShiftPressed ? -1 : 1);
      return true;
    }
    if (event.matches(LogicalKey.keyQ, ctrl: true)) {
      shutdownApp();
      return true;
    }
    if (event.matches(LogicalKey.keyT, ctrl: true)) {
      setState(() => _themeIndex = (_themeIndex + 1) % _themes.length);
      return true;
    }
    if (event.matches(LogicalKey.keyF, ctrl: true)) {
      _cycleFocusPresentation();
      return true;
    }
    if (event.matches(LogicalKey.pageDown, ctrl: true)) {
      _cyclePage(1);
      return true;
    }
    if (event.matches(LogicalKey.pageUp, ctrl: true)) {
      _cyclePage(-1);
      return true;
    }
    if (event.logicalKey == LogicalKey.pageDown) {
      _scrollController.scrollDown(_scrollController.viewportDimension);
      return true;
    }
    if (event.logicalKey == LogicalKey.pageUp) {
      _scrollController.scrollUp(_scrollController.viewportDimension);
      return true;
    }
    if (event.logicalKey == LogicalKey.home) {
      _scrollController.jumpTo(0);
      return true;
    }
    if (event.logicalKey == LogicalKey.end) {
      _scrollController.jumpTo(_scrollController.maxScrollExtent);
      return true;
    }
    return false;
  }

  void _cycleFocusPresentation() {
    final values = FocusPresentation.values;
    setState(
      () => _focusPresentation =
          values[(values.indexOf(_focusPresentation) + 1) % values.length],
    );
  }

  bool _isFocused(String id) => _focus == id;

  Color _focusFill(TuiThemeData theme, bool focused) {
    if (!focused) return theme.surface;
    return switch (_focusPresentation) {
      FocusPresentation.filledRow ||
      FocusPresentation.combined => theme.selectionColor,
      _ => theme.surface,
    };
  }

  Color _focusFillTextColor(TuiThemeData theme, bool focused) {
    if (!focused) return theme.onSurface;
    return switch (_focusPresentation) {
      FocusPresentation.filledRow => theme.onBackground,
      _ => theme.onSurface,
    };
  }

  BoxBorder _normalBorder(TuiThemeData theme) =>
      BoxBorder.all(color: theme.outlineVariant, style: BoxBorderStyle.rounded);

  BoxBorder _focusedBorder(TuiThemeData theme) => switch (_focusPresentation) {
    FocusPresentation.borderOnly || FocusPresentation.combined => BoxBorder.all(
      color: theme.primary,
      style: BoxBorderStyle.bold,
    ),
    _ => BoxBorder.all(color: theme.outline, style: BoxBorderStyle.rounded),
  };

  BoxBorder _borderFor(TuiThemeData theme, bool focused) =>
      focused ? _focusedBorder(theme) : _normalBorder(theme);

  TextStyle _labelStyle(TuiThemeData theme, bool focused) {
    final base = TextStyle(
      color: focused ? theme.primary : theme.onBackground,
      fontWeight: focused && _focusPresentation != FocusPresentation.borderOnly
          ? FontWeight.bold
          : FontWeight.normal,
    );
    if (focused && _focusPresentation == FocusPresentation.emphasisText) {
      return base.copyWith(
        fontWeight: FontWeight.bold,
        decoration: TextDecoration.underline,
      );
    }
    return base;
  }

  TextStyle _muted(TuiThemeData theme) => TextStyle(color: theme.outline);

  Component _shell(
    TuiThemeData theme,
    String id,
    String label,
    Component editor, {
    String? help,
    String? error,
    bool required = false,
  }) {
    final focused = _isFocused(id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${focused ? '>' : ' '} $label${required ? ' *' : ''}',
          style: _labelStyle(theme, focused),
        ),
        editor,
        if (error != null) Text(error, style: TextStyle(color: theme.error)),
        if (help != null) Text(help, style: _muted(theme)),
      ],
    );
  }

  Component _panel(
    TuiThemeData theme,
    String id,
    Component child, {
    double? width,
  }) {
    final focused = _isFocused(id);
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: _focusFill(theme, focused),
        border: _borderFor(theme, focused),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: child,
    );
  }

  Component _textInput(
    TuiThemeData theme,
    String id,
    TextEditingController controller, {
    String? placeholder,
    bool obscure = false,
    int maxLines = 1,
    bool readOnly = false,
    bool Function(KeyboardEvent event)? onKeyEvent,
    double width = 38,
  }) {
    final focused = _isFocused(id);
    return TextField(
      key: ValueKey('field-$id'),
      controller: controller,
      focused: focused,
      readOnly: readOnly,
      obscureText: obscure,
      maxLines: maxLines,
      width: width,
      placeholder: placeholder,
      placeholderStyle: _muted(theme),
      style: TextStyle(color: theme.onSurface),
      cursorColor: theme.primary,
      selectionColor: theme.selectionColor,
      onChanged: (_) => setState(() {}),
      onKeyEvent: onKeyEvent,
      decoration: InputDecoration(
        border: _normalBorder(theme),
        focusedBorder: _focusedBorder(theme),
        fillColor: _focusFill(theme, focused),
        contentPadding: const EdgeInsets.symmetric(horizontal: 1),
      ),
    );
  }

  Component _action(
    TuiThemeData theme,
    String id,
    String label,
    void Function() activate, {
    bool primary = false,
    bool danger = false,
  }) {
    final focused = _isFocused(id);
    final color = danger
        ? theme.error
        : primary
        ? theme.primary
        : theme.onSurface;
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
          color: _focusFill(theme, focused),
          border: _borderFor(theme, focused),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 1),
        child: Text(
          '${focused ? '>' : ' '} $label ',
          style: TextStyle(
            color: focused ? _focusFillTextColor(theme, true) : color,
            fontWeight: primary || focused
                ? FontWeight.bold
                : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Component _section(
    TuiThemeData theme,
    String title,
    List<Component> children,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 1),
      decoration: BoxDecoration(
        color: theme.surface,
        border: BoxBorder.all(color: theme.outlineVariant),
        title: BorderTitle(
          text: title,
          style: TextStyle(color: theme.primary),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Component _responsivePair(Component left, Component right) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 96) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: left),
              const SizedBox(width: 1),
              Expanded(child: right),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [left, right],
        );
      },
    );
  }

  bool _activation(KeyboardEvent event) =>
      event.logicalKey == LogicalKey.enter ||
      event.logicalKey == LogicalKey.space;

  bool _clearKey(KeyboardEvent event) =>
      event.matches(LogicalKey.keyU, ctrl: true);

  @override
  Component build(BuildContext context) {
    return TuiTheme(
      data: _theme,
      child: Builder(
        builder: (context) {
          final theme = TuiTheme.of(context);
          return Focusable(
            focused: true,
            onKeyEvent: _rootKey,
            child: Container(
              decoration: BoxDecoration(color: theme.background),
              padding: const EdgeInsets.all(1),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _header(theme),
                      Expanded(
                        child: SingleChildScrollView(
                          keyboardScrollable: false,
                          controller: _scrollController,
                          child: switch (_page) {
                            GalleryPage.text => _textPage(theme),
                            GalleryPage.choice => _choicePage(theme),
                            GalleryPage.numericDateTime => _numericDateTimePage(
                              theme,
                            ),
                            GalleryPage.fileColor => _fileColorPage(theme),
                            GalleryPage.statesActions => _statesActionsPage(
                              theme,
                            ),
                          },
                        ),
                      ),
                      _footer(theme),
                    ],
                  ),
                  if (_confirmingReset)
                    Center(child: _resetConfirmation(theme)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Component _header(TuiThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'THEMED COMPONENT GALLERY',
              style: TextStyle(
                color: theme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Text('  throwaway prototype'),
          ],
        ),
        Row(
          children: [
            _action(theme, 'theme', 'Theme: ${_themes[_themeIndex].name}', () {
              setState(() => _themeIndex = (_themeIndex + 1) % _themes.length);
            }),
            const SizedBox(width: 1),
            _action(
              theme,
              'focusStyle',
              'Focus: ${_focusNames[_focusPresentation]}',
              _cycleFocusPresentation,
            ),
            const SizedBox(width: 1),
            _action(theme, 'previousPage', '< Page', () => _cyclePage(-1)),
            const SizedBox(width: 1),
            _action(
              theme,
              'nextPage',
              'Page >',
              () => _cyclePage(1),
              primary: true,
            ),
          ],
        ),
        Text(
          'Tab focus • Ctrl+T theme • Ctrl+F focus • Ctrl+PgUp/Dn page • PgUp/Dn scroll • Ctrl+Q quit',
          style: _muted(theme),
        ),
        Text(
          'Page ${_pageIndex + 1}/${GalleryPage.values.length}: ${_pageTitles[_page]}',
          style: TextStyle(color: theme.secondary),
        ),
      ],
    );
  }

  Component _footer(TuiThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(),
        Text(
          _status,
          style: TextStyle(color: _statusIsError ? theme.error : theme.warning),
        ),
        Text(
          'focus=$_focus theme=${_themes[_themeIndex].name} focusStyle=${_focusNames[_focusPresentation]}',
          style: _muted(theme),
        ),
      ],
    );
  }

  Component _textPage(TuiThemeData theme) {
    final section0 = _section(theme, 'Core text', [
      _shell(
        theme,
        'name',
        'Single-line text',
        _textInput(theme, 'name', _name, placeholder: 'Your name'),
        help: 'InputDecoration supplies normal and focused borders.',
        required: true,
      ),
      _shell(
        theme,
        'feedback',
        'Multiline text',
        _textInput(theme, 'feedback', _feedback, maxLines: 3),
        help: 'Plain Enter should insert a newline in the real package.',
      ),
      _shell(
        theme,
        'search',
        'Search',
        _textInput(theme, 'search', _search, placeholder: 'Search topics'),
      ),
    ]);
    final section1 = _section(theme, 'Contact and credentials', [
      _shell(theme, 'email', 'Email', _textInput(theme, 'email', _email)),
      _shell(theme, 'url', 'URL', _textInput(theme, 'url', _url)),
      _shell(theme, 'phone', 'Telephone', _textInput(theme, 'phone', _phone)),
      _shell(
        theme,
        'password',
        'Password',
        Row(
          children: [
            _textInput(
              theme,
              'password',
              _password,
              obscure: !_passwordVisible,
              width: 28,
            ),
            const SizedBox(width: 1),
            _action(
              theme,
              'passwordReveal',
              _passwordVisible ? 'Hide' : 'Show',
              () {
                setState(() => _passwordVisible = !_passwordVisible);
              },
            ),
          ],
        ),
        help: 'Reveal is opt-in; review output should use a fixed mask.',
      ),
      _shell(
        theme,
        'suggestion',
        'Free text with inline suggestions',
        _suggestionInput(theme),
        help: 'Arrow Down enters suggestions; Enter accepts highlighted hint.',
      ),
    ]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [_responsivePair(section0, section1)],
    );
  }

  Component _suggestionInput(TuiThemeData theme) {
    final suggestions = ['London', 'Lisbon', 'Lille']
        .where(
          (item) =>
              item.toLowerCase().startsWith(_suggestion.text.toLowerCase()),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _textInput(
          theme,
          'suggestion',
          _suggestion,
          placeholder: 'Type a city',
          onKeyEvent: (event) {
            if (event.logicalKey == LogicalKey.arrowDown &&
                suggestions.isNotEmpty) {
              setState(() {
                _suggestionActive = true;
                _suggestionIndex = (_suggestionIndex + 1) % suggestions.length;
              });
              return true;
            }
            if (_suggestionActive &&
                event.logicalKey == LogicalKey.enter &&
                suggestions.isNotEmpty) {
              _suggestion.text =
                  suggestions[_suggestionIndex.clamp(
                    0,
                    suggestions.length - 1,
                  )];
              setState(() => _suggestionActive = false);
              return true;
            }
            if (event.logicalKey == LogicalKey.escape) {
              setState(() => _suggestionActive = false);
              return true;
            }
            return false;
          },
        ),
        if (_isFocused('suggestion') && suggestions.isNotEmpty)
          for (var i = 0; i < suggestions.length; i++)
            Text(
              ' ${_suggestionActive && i == _suggestionIndex ? '>' : ' '} ${suggestions[i]}',
              style: TextStyle(
                color: _suggestionActive && i == _suggestionIndex
                    ? theme.primary
                    : theme.outline,
                backgroundColor: _suggestionActive && i == _suggestionIndex
                    ? theme.selectionColor
                    : null,
              ),
            ),
      ],
    );
  }

  Component _choicePage(TuiThemeData theme) {
    final section0 = _section(theme, 'Single choice', [
      _shell(
        theme,
        'radio',
        'Radio list',
        _radioList(theme),
        help: 'Arrows move • Space/Enter select • Ctrl+U clears',
      ),
      _shell(
        theme,
        'select',
        'Compact single-select',
        _compactSelect(theme),
        help: 'Enter/Space opens; Escape closes unchanged',
      ),
    ]);
    final section1 = _section(theme, 'Multiple choice', [
      _shell(
        theme,
        'checkboxGroup',
        'Checkbox group',
        _checkboxGroup(theme),
        help: 'Null until touched; selection order is preserved',
      ),
      _shell(
        theme,
        'multiSelect',
        'Compact multi-select',
        _compactMultiSelect(theme),
        help: 'Space toggles temporary state; Enter commits; Escape cancels',
      ),
    ]);
    final section2 = _section(theme, 'Boolean controls', [
      Row(
        children: [
          _booleanControl(theme, 'standalone', 'Checkbox', _standalone, () {
            setState(() => _standalone = !_standalone);
          }),
          const SizedBox(width: 2),
          _booleanControl(theme, 'switch', 'Switch', _switchValue, () {
            setState(() => _switchValue = !_switchValue);
          }, isSwitch: true),
          const SizedBox(width: 2),
          _confirmControl(theme),
        ],
      ),
      Text(
        ' Confirm is nullable: arrows highlight, Y/N answer, Ctrl+U clears.',
        style: _muted(theme),
      ),
    ]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _responsivePair(section0, section1),
        section2,
        Text(
          'radio=$_radioAnswer select=$_selectAnswer checks=$_checkboxAnswer multi=$_multiAnswer bool=$_standalone switch=$_switchValue confirm=$_confirm',
          style: _muted(theme),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Component _radioList(TuiThemeData theme) {
    final focused = _isFocused('radio');
    return Focusable(
      focused: focused,
      onKeyEvent: (event) {
        if (event.logicalKey == LogicalKey.arrowUp ||
            event.logicalKey == LogicalKey.arrowDown) {
          final delta = event.logicalKey == LogicalKey.arrowDown ? 1 : -1;
          for (var step = 0; step < _contactOptions.length; step++) {
            _radioIndex =
                (_radioIndex + delta + _contactOptions.length) %
                _contactOptions.length;
            if (!_contactOptions[_radioIndex].disabled) break;
          }
          setState(() {});
          return true;
        }
        if (_activation(event)) {
          if (!_contactOptions[_radioIndex].disabled) {
            setState(() => _radioAnswer = _contactOptions[_radioIndex].value);
          }
          return true;
        }
        if (_clearKey(event)) {
          setState(() => _radioAnswer = null);
          return true;
        }
        return false;
      },
      child: _panel(
        theme,
        'radio',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < _contactOptions.length; i++)
              _optionLine(
                theme,
                focused && i == _radioIndex,
                '${_radioAnswer == _contactOptions[i].value ? '(•)' : '( )'} ${_contactOptions[i].label}${_contactOptions[i].disabled ? ' (unavailable)' : ''}',
                disabled: _contactOptions[i].disabled,
              ),
          ],
        ),
        width: 38,
      ),
    );
  }

  Component _optionLine(
    TuiThemeData theme,
    bool highlighted,
    String text, {
    bool disabled = false,
  }) {
    return Text(
      '${highlighted ? '>' : ' '} $text',
      style: TextStyle(
        color: disabled
            ? theme.outline
            : highlighted
            ? theme.onPrimary
            : theme.onSurface,
        backgroundColor: highlighted ? theme.primary : null,
        fontWeight:
            highlighted && _focusPresentation == FocusPresentation.emphasisText
            ? FontWeight.bold
            : FontWeight.normal,
      ),
    );
  }

  Component _compactSelect(TuiThemeData theme) {
    final focused = _isFocused('select');
    final selected = _contactOptions
        .where((o) => o.value == _selectAnswer)
        .firstOrNull;
    return Focusable(
      focused: focused,
      onKeyEvent: (event) {
        if (_clearKey(event)) {
          setState(() => _selectAnswer = null);
          return true;
        }
        if (!_selectOpen && _activation(event)) {
          setState(() => _selectOpen = true);
          return true;
        }
        if (_selectOpen) {
          if (event.logicalKey == LogicalKey.escape) {
            setState(() => _selectOpen = false);
            return true;
          }
          if (event.logicalKey == LogicalKey.arrowUp ||
              event.logicalKey == LogicalKey.arrowDown) {
            final delta = event.logicalKey == LogicalKey.arrowDown ? 1 : -1;
            for (var step = 0; step < _contactOptions.length; step++) {
              _selectIndex =
                  (_selectIndex + delta + _contactOptions.length) %
                  _contactOptions.length;
              if (!_contactOptions[_selectIndex].disabled) break;
            }
            setState(() {});
            return true;
          }
          if (_activation(event)) {
            if (!_contactOptions[_selectIndex].disabled) {
              setState(() {
                _selectAnswer = _contactOptions[_selectIndex].value;
                _selectOpen = false;
              });
            }
            return true;
          }
        }
        return false;
      },
      child: _panel(
        theme,
        'select',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${selected?.label ?? 'Select…'} ${_selectOpen ? '^' : 'v'}',
              style: TextStyle(color: _focusFillTextColor(theme, focused)),
            ),
            if (_selectOpen)
              for (var i = 0; i < _contactOptions.length; i++)
                _optionLine(
                  theme,
                  i == _selectIndex,
                  '${_selectAnswer == _contactOptions[i].value ? '●' : '○'} ${_contactOptions[i].label}${_contactOptions[i].disabled ? ' (unavailable)' : ''}',
                  disabled: _contactOptions[i].disabled,
                ),
          ],
        ),
        width: 38,
      ),
    );
  }

  Component _checkboxGroup(TuiThemeData theme) {
    final focused = _isFocused('checkboxGroup');
    return Focusable(
      focused: focused,
      onKeyEvent: (event) {
        if (event.logicalKey == LogicalKey.arrowUp ||
            event.logicalKey == LogicalKey.arrowDown) {
          final delta = event.logicalKey == LogicalKey.arrowDown ? 1 : -1;
          setState(
            () => _checkboxIndex =
                (_checkboxIndex + delta + _topicOptions.length) %
                _topicOptions.length,
          );
          return true;
        }
        if (_activation(event)) {
          final value = _topicOptions[_checkboxIndex].value;
          final current = List<String>.of(_checkboxAnswer ?? const []);
          if (current.contains(value)) {
            current.remove(value);
          } else {
            current.add(value);
          }
          setState(() => _checkboxAnswer = current);
          return true;
        }
        if (_clearKey(event)) {
          setState(() => _checkboxAnswer = null);
          return true;
        }
        return false;
      },
      child: _panel(
        theme,
        'checkboxGroup',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < _topicOptions.length; i++)
              _optionLine(
                theme,
                focused && i == _checkboxIndex,
                '[${(_checkboxAnswer ?? const []).contains(_topicOptions[i].value) ? 'x' : ' '}] ${_topicOptions[i].label}',
              ),
          ],
        ),
        width: 38,
      ),
    );
  }

  Component _compactMultiSelect(TuiThemeData theme) {
    final focused = _isFocused('multiSelect');
    final labels = (_multiAnswer ?? const [])
        .map((value) => _topicOptions.firstWhere((o) => o.value == value).label)
        .join(', ');
    return Focusable(
      focused: focused,
      onKeyEvent: (event) {
        if (_clearKey(event)) {
          setState(() {
            if (_multiOpen) {
              _multiTemp.clear();
            } else {
              _multiAnswer = null;
            }
          });
          return true;
        }
        if (!_multiOpen && _activation(event)) {
          setState(() {
            _multiTemp = List.of(_multiAnswer ?? const []);
            _multiOpen = true;
          });
          return true;
        }
        if (_multiOpen) {
          if (event.logicalKey == LogicalKey.escape) {
            setState(() => _multiOpen = false);
            return true;
          }
          if (event.logicalKey == LogicalKey.arrowUp ||
              event.logicalKey == LogicalKey.arrowDown) {
            final delta = event.logicalKey == LogicalKey.arrowDown ? 1 : -1;
            setState(
              () => _multiIndex =
                  (_multiIndex + delta + _topicOptions.length) %
                  _topicOptions.length,
            );
            return true;
          }
          if (event.logicalKey == LogicalKey.space) {
            final value = _topicOptions[_multiIndex].value;
            setState(() {
              if (_multiTemp.contains(value)) {
                _multiTemp.remove(value);
              } else {
                _multiTemp.add(value);
              }
            });
            return true;
          }
          if (event.logicalKey == LogicalKey.enter) {
            setState(() {
              _multiAnswer = List.of(_multiTemp);
              _multiOpen = false;
            });
            return true;
          }
        }
        return false;
      },
      child: _panel(
        theme,
        'multiSelect',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_multiAnswer == null
                  ? 'Select…'
                  : labels.isEmpty
                  ? '(empty selection)'
                  : labels} ${_multiOpen ? '^' : 'v'}',
              style: TextStyle(color: _focusFillTextColor(theme, focused)),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
            if (_multiOpen)
              for (var i = 0; i < _topicOptions.length; i++)
                _optionLine(
                  theme,
                  i == _multiIndex,
                  '[${_multiTemp.contains(_topicOptions[i].value) ? 'x' : ' '}] ${_topicOptions[i].label}',
                ),
            if (_multiOpen)
              Text(' Enter=done Escape=cancel', style: _muted(theme)),
          ],
        ),
        width: 38,
      ),
    );
  }

  Component _booleanControl(
    TuiThemeData theme,
    String id,
    String label,
    bool value,
    void Function() toggle, {
    bool isSwitch = false,
  }) {
    final focused = _isFocused(id);
    return Focusable(
      focused: focused,
      onKeyEvent: (event) {
        if (_activation(event)) {
          toggle();
          return true;
        }
        return false;
      },
      child: Container(
        decoration: BoxDecoration(
          color: _focusFill(theme, focused),
          border: _borderFor(theme, focused),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 1),
        child: Text(
          isSwitch
              ? '${value ? '[on ]' : '[off]'} $label'
              : '[${value ? 'x' : ' '}] $label',
          style: TextStyle(color: _focusFillTextColor(theme, focused)),
        ),
      ),
    );
  }

  Component _confirmControl(TuiThemeData theme) {
    final focused = _isFocused('confirm');
    Component confirmText(YesNo answer, String word) {
      final highlighted = focused && _confirmHighlight == answer;
      final selected = _confirm == answer;
      return Text(
        ' ${highlighted ? '>' : ' '}${selected ? '●' : '○'} $word ',
        style: TextStyle(
          color: highlighted ? theme.primary : theme.onSurface,
          backgroundColor:
              highlighted && _focusPresentation != FocusPresentation.borderOnly
              ? theme.selectionColor
              : null,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
      );
    }

    return Focusable(
      focused: focused,
      onKeyEvent: (event) {
        if (event.logicalKey == LogicalKey.arrowLeft ||
            event.logicalKey == LogicalKey.arrowRight) {
          setState(
            () => _confirmHighlight = event.logicalKey == LogicalKey.arrowRight
                ? YesNo.no
                : YesNo.yes,
          );
          return true;
        }
        if (event.logicalKey == LogicalKey.keyY) {
          setState(() => _confirm = YesNo.yes);
          return true;
        }
        if (event.logicalKey == LogicalKey.keyN) {
          setState(() => _confirm = YesNo.no);
          return true;
        }
        if (_activation(event)) {
          setState(() => _confirm = _confirmHighlight);
          return true;
        }
        if (_clearKey(event)) {
          setState(() => _confirm = null);
          return true;
        }
        return false;
      },
      child: _panel(
        theme,
        'confirm',
        Row(
          children: [
            confirmText(YesNo.yes, 'Yes'),
            confirmText(YesNo.no, 'No'),
          ],
        ),
        width: 24,
      ),
    );
  }

  Component _numericDateTimePage(TuiThemeData theme) {
    final section0 = _section(theme, 'Numeric text and range', [
      _shell(
        theme,
        'integer',
        'Integer numeric text',
        _textInput(
          theme,
          'integer',
          _integer,
          onKeyEvent: (event) => _numericStep(event, _integer, integer: true),
        ),
      ),
      _shell(
        theme,
        'decimal',
        'Decimal numeric text',
        _textInput(
          theme,
          'decimal',
          _decimal,
          onKeyEvent: (event) => _numericStep(event, _decimal),
        ),
      ),
      _shell(
        theme,
        'intRange',
        'Integer range',
        _rangeControl(theme, 'intRange', true),
      ),
      _shell(
        theme,
        'decimalRange',
        'Decimal range',
        _rangeControl(theme, 'decimalRange', false),
      ),
    ]);
    final section1 = _section(theme, 'Segmented date/time editors', [
      _shell(
        theme,
        'date',
        'Date',
        _segmented(theme, 'date', _date, ['-', '-']),
      ),
      _shell(
        theme,
        'month',
        'Month',
        _segmented(theme, 'month', _month, ['-']),
      ),
      _shell(
        theme,
        'week',
        'ISO week',
        _segmented(theme, 'week', _week, ['-W']),
      ),
      _shell(theme, 'time', 'Time', _segmented(theme, 'time', _time, [':'])),
      _shell(
        theme,
        'dateTime',
        'Local date-time',
        _segmented(theme, 'dateTime', _dateTime, ['-', '-', 'T', ':']),
      ),
      Text(
        'Digits type; arrows move/adjust; Backspace creates partial input.',
        style: _muted(theme),
      ),
    ]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [_responsivePair(section0, section1)],
    );
  }

  bool _numericStep(
    KeyboardEvent event,
    TextEditingController controller, {
    bool integer = false,
  }) {
    if (event.logicalKey != LogicalKey.arrowUp &&
        event.logicalKey != LogicalKey.arrowDown) {
      return false;
    }
    final delta = event.logicalKey == LogicalKey.arrowUp ? 1 : -1;
    if (integer) {
      final value = int.tryParse(controller.text.trim()) ?? 0;
      controller.text = '${value + delta}';
    } else {
      final value = double.tryParse(controller.text.trim()) ?? 0;
      controller.text = (value + delta * 0.1).toStringAsFixed(1);
    }
    controller.selection = TextSelection.collapsed(
      offset: controller.text.length,
    );
    return true;
  }

  Component _rangeControl(TuiThemeData theme, String id, bool integer) {
    final focused = _isFocused(id);
    final min = 0.0;
    final max = integer ? 100.0 : 5.0;
    final step = integer ? 1.0 : 0.5;
    final value = integer ? _intRange.toDouble() : _decimalRange;
    void setValue(double next) {
      setState(() {
        final clamped = next.clamp(min, max).toDouble();
        if (integer) {
          _intRange = clamped.round();
        } else {
          _decimalRange = clamped;
        }
      });
    }

    final cells = 18;
    final position = ((value - min) / (max - min) * (cells - 1)).round();
    final track =
        '[${List.generate(cells, (i) => i == position ? '#' : '-').join()}]';
    return Focusable(
      focused: focused,
      onKeyEvent: (event) {
        if (event.logicalKey == LogicalKey.arrowLeft) {
          setValue(value - step);
          return true;
        }
        if (event.logicalKey == LogicalKey.arrowRight) {
          setValue(value + step);
          return true;
        }
        if (event.logicalKey == LogicalKey.arrowDown ||
            event.logicalKey == LogicalKey.pageDown) {
          setValue(value - step * 10);
          return true;
        }
        if (event.logicalKey == LogicalKey.arrowUp ||
            event.logicalKey == LogicalKey.pageUp) {
          setValue(value + step * 10);
          return true;
        }
        if (event.logicalKey == LogicalKey.home) {
          setValue(min);
          return true;
        }
        if (event.logicalKey == LogicalKey.end) {
          setValue(max);
          return true;
        }
        return false;
      },
      child: _panel(
        theme,
        id,
        Text(
          '$track ${integer ? _intRange : _decimalRange.toStringAsFixed(1)}',
          style: TextStyle(color: _focusFillTextColor(theme, focused)),
        ),
        width: 28,
      ),
    );
  }

  Component _segmented(
    TuiThemeData theme,
    String id,
    SegmentedDraft draft,
    List<String> separators,
  ) {
    final focused = _isFocused(id);
    return Focusable(
      focused: focused,
      onKeyEvent: (event) {
        if (event.logicalKey == LogicalKey.arrowLeft) {
          setState(
            () => draft.index =
                (draft.index - 1 + draft.values.length) % draft.values.length,
          );
          return true;
        }
        if (event.logicalKey == LogicalKey.arrowRight) {
          setState(() => draft.index = (draft.index + 1) % draft.values.length);
          return true;
        }
        if (event.logicalKey == LogicalKey.arrowUp ||
            event.logicalKey == LogicalKey.arrowDown) {
          final delta = event.logicalKey == LogicalKey.arrowUp ? 1 : -1;
          final i = draft.index;
          final current = int.tryParse(draft.values[i]) ?? draft.minimums[i];
          final next = (current + delta).clamp(
            draft.minimums[i],
            draft.maximums[i],
          );
          setState(
            () =>
                draft.values[i] = next.toString().padLeft(draft.widths[i], '0'),
          );
          return true;
        }
        if (event.logicalKey == LogicalKey.backspace) {
          final i = draft.index;
          setState(() {
            if (draft.values[i].isNotEmpty) {
              draft.values[i] = draft.values[i].substring(
                0,
                draft.values[i].length - 1,
              );
            } else if (i > 0) {
              draft.index = i - 1;
            }
          });
          return true;
        }
        final char = event.character;
        if (char != null &&
            char.codeUnitAt(0) >= 48 &&
            char.codeUnitAt(0) <= 57) {
          final i = draft.index;
          setState(() {
            if (draft.values[i].length >= draft.widths[i]) {
              draft.values[i] = char;
            } else {
              draft.values[i] += char;
            }
            if (draft.values[i].length >= draft.widths[i] &&
                i < draft.values.length - 1) {
              draft.index = i + 1;
            }
          });
          return true;
        }
        return false;
      },
      child: _panel(
        theme,
        id,
        width: (() {
          final separatorWidth = separators.fold<int>(
            0,
            (total, separator) => total + separator.length,
          );
          final contentWidth =
              draft.widths.fold<int>(0, (total, width) => total + width) +
              separatorWidth +
              4;
          return contentWidth.toDouble();
        })(),
        Row(
          children: [
            for (var i = 0; i < draft.values.length; i++) ...[
              if (i > 0)
                Text(separators[i - 1], style: TextStyle(color: theme.outline)),
              Container(
                decoration: BoxDecoration(
                  color:
                      focused &&
                          draft.index == i &&
                          _focusPresentation != FocusPresentation.borderOnly
                      ? theme.selectionColor
                      : null,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 0),
                child: Text(
                  draft.values[i].padRight(draft.widths[i], '_'),
                  style: TextStyle(
                    color: focused && draft.index == i
                        ? theme.primary
                        : _focusFillTextColor(theme, focused),
                    fontWeight: focused && draft.index == i
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Component _fileColorPage(TuiThemeData theme) {
    final fileSection = _section(theme, 'File input', [
      _shell(
        theme,
        'fileText',
        'Typed path',
        _textInput(theme, 'fileText', _filePath),
        help: 'Path value only; contents are not loaded.',
      ),
      _shell(
        theme,
        'filePicker',
        'Keyboard picker',
        _filePicker(theme),
        help:
            'Up/Down move • Enter enters dirs/selects files • Backspace parent',
      ),
      Text(
        _fileStatus,
        style: _muted(theme),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    ]);
    final colorSection = _section(theme, 'Color input', [
      _shell(
        theme,
        'colorText',
        'Validated color text',
        _textInput(
          theme,
          'colorText',
          _colorText,
          placeholder: '#663399 or rebeccapurple',
        ),
      ),
      _shell(
        theme,
        'colorPalette',
        'Labeled swatch grid',
        _colorPalette(theme),
        help: 'Arrows move two-dimensionally; Enter inserts canonical hex',
      ),
      _colorPreview(theme),
    ]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [_responsivePair(fileSection, colorSection)],
    );
  }

  Component _statesActionsPage(TuiThemeData theme) {
    final participation = _section(theme, 'Participation and actions', [
      _shell(
        theme,
        'readOnly',
        'Read-only field',
        _textInput(theme, 'readOnly', _readOnlyValue, readOnly: true),
        help: 'Focusable and submitted, but mutation keys are blocked.',
      ),
      Text(' Disabled field (retained, skipped, muted)', style: _muted(theme)),
      Container(
        width: 38,
        decoration: BoxDecoration(
          color: theme.surface,
          border: BoxBorder.all(color: theme.outlineVariant),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 1),
        child: Text('Disabled answer retained', style: _muted(theme)),
      ),
      Text(
        ' Hidden values participate in submission but are not rendered as editable fields.',
        style: _muted(theme),
      ),
      Row(
        children: [
          _action(theme, 'validate', 'Validate', () {
            setState(() {
              _statusIsError = true;
              _status = '2 fields need attention (demo status).';
            });
          }, primary: true),
          const SizedBox(width: 1),
          _action(theme, 'reset', 'Reset', () {
            setState(() {
              _confirmingReset = true;
              _focus = 'modalCancel';
            });
          }, danger: true),
          const SizedBox(width: 1),
          _action(theme, 'cancel', 'Cancel', () {
            setState(() {
              _statusIsError = false;
              _status = 'Cancel is app-owned; no effect in this gallery.';
            });
          }),
        ],
      ),
    ]);
    final multiStep = _section(theme, 'Multi-step form frame', [
      Text(
        ' Step 2 of 4 — Contact details',
        style: TextStyle(color: theme.secondary, fontWeight: FontWeight.bold),
      ),
      Text(' [#####-----] 50%', style: TextStyle(color: theme.primary)),
      Text(
        ' Inactive steps retain answers; Finish rechecks the full draft.',
        style: _muted(theme),
      ),
    ]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [_responsivePair(participation, multiStep)],
    );
  }

  Component _filePicker(TuiThemeData theme) {
    final focused = _isFocused('filePicker');
    return Focusable(
      focused: focused,
      onKeyEvent: (event) {
        if (event.logicalKey == LogicalKey.arrowUp ||
            event.logicalKey == LogicalKey.arrowDown) {
          if (_pickerEntries.isNotEmpty) {
            final delta = event.logicalKey == LogicalKey.arrowDown ? 1 : -1;
            setState(
              () => _pickerIndex =
                  (_pickerIndex + delta + _pickerEntries.length) %
                  _pickerEntries.length,
            );
          }
          return true;
        }
        if (event.logicalKey == LogicalKey.backspace ||
            event.logicalKey == LogicalKey.arrowLeft) {
          setState(() {
            _pickerDirectory = _pickerDirectory.parent;
            _loadPickerEntries();
          });
          return true;
        }
        if (_activation(event) && _pickerEntries.isNotEmpty) {
          final entity = _pickerEntries[_pickerIndex];
          if (entity is Directory) {
            setState(() {
              _pickerDirectory = entity;
              _loadPickerEntries();
            });
          } else {
            _filePath.text = entity.path;
            _filePath.selection = TextSelection.collapsed(
              offset: entity.path.length,
            );
            setState(() => _fileStatus = 'Selected ${entity.path}');
          }
          return true;
        }
        return false;
      },
      child: _panel(
        theme,
        'filePicker',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'dir: ${_pickerDirectory.path}',
              style: TextStyle(color: theme.secondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (_pickerEntries.isEmpty)
              Text('(no entries)', style: _muted(theme)),
            for (var i = 0; i < _pickerEntries.length; i++)
              _optionLine(
                theme,
                focused && i == _pickerIndex,
                '${_pickerEntries[i] is Directory ? '/' : ' '} ${_pickerEntries[i].uri.pathSegments.where((s) => s.isNotEmpty).last}',
              ),
          ],
        ),
        width: 52,
      ),
    );
  }

  Color? _parseColor(String input) {
    final value = input.trim().toLowerCase().replaceAll(' ', '');
    for (final swatch in _swatches) {
      if (value == swatch.name ||
          value == 'rebeccapurple' && swatch.name == 'rebecca') {
        return swatch.color;
      }
    }

    int? alphaValue(String text) {
      if (text.endsWith('%')) {
        final percent = double.tryParse(text.substring(0, text.length - 1));
        if (percent == null || percent < 0 || percent > 100) return null;
        return (percent / 100 * 255).round();
      }
      final alpha = double.tryParse(text);
      if (alpha == null || alpha < 0 || alpha > 1) return null;
      return (alpha * 255).round();
    }

    final hexMatch = RegExp(
      r'^#(?:[0-9a-f]{3}|[0-9a-f]{4}|[0-9a-f]{6}|[0-9a-f]{8})$',
    ).hasMatch(value);
    if (hexMatch) {
      var hex = value.substring(1);
      if (hex.length == 3 || hex.length == 4) {
        hex = hex.split('').map((c) => c + c).join();
      }
      final hasAlpha = hex.length == 8;
      final rgbHex = hasAlpha ? hex.substring(0, 6) : hex;
      final rgb = int.parse(rgbHex, radix: 16);
      final alpha = hasAlpha ? int.parse(hex.substring(6), radix: 16) : 255;
      return Color.fromARGB(
        alpha,
        (rgb >> 16) & 0xff,
        (rgb >> 8) & 0xff,
        rgb & 0xff,
      );
    }

    final functionMatch = RegExp(r'^(rgba?|hsla?)\(([^)]+)\)$')
        .firstMatch(value);
    if (functionMatch != null) {
      final kind = functionMatch.group(1)!;
      final parts = functionMatch.group(2)!.split(',');
      final isRgb = kind.startsWith('rgb');
      final expectedLength = kind.endsWith('a') ? 4 : 3;
      if (parts.length != expectedLength) return null;
      if (isRgb) {
        final channels = <int>[];
        for (final part in parts.take(3)) {
          final channel = int.tryParse(part);
          if (channel == null || channel < 0 || channel > 255) return null;
          channels.add(channel);
        }
        final alpha = parts.length == 4 ? alphaValue(parts[3]) : 255;
        if (alpha == null) return null;
        return Color.fromARGB(alpha, channels[0], channels[1], channels[2]);
      }

      if (!parts[1].endsWith('%') || !parts[2].endsWith('%')) return null;
      final hue = double.tryParse(parts[0]);
      final saturation = double.tryParse(
        parts[1].substring(0, parts[1].length - 1),
      );
      final lightness = double.tryParse(
        parts[2].substring(0, parts[2].length - 1),
      );
      final alpha = parts.length == 4 ? alphaValue(parts[3]) : 255;
      if (hue == null ||
          saturation == null ||
          lightness == null ||
          saturation < 0 ||
          saturation > 100 ||
          lightness < 0 ||
          lightness > 100 ||
          alpha == null) {
        return null;
      }

      final h = (hue % 360) / 360;
      final sat = saturation / 100;
      final light = lightness / 100;
      double hueToRgb(double p, double q, double t) {
        var turn = t;
        if (turn < 0) turn += 1;
        if (turn > 1) turn -= 1;
        if (turn < 1 / 6) return p + (q - p) * 6 * turn;
        if (turn < 1 / 2) return q;
        if (turn < 2 / 3) return p + (q - p) * (2 / 3 - turn) * 6;
        return p;
      }

      if (sat == 0) {
        final gray = (light * 255).round();
        return Color.fromARGB(alpha, gray, gray, gray);
      }
      final q = light < 0.5 ? light * (1 + sat) : light + sat - light * sat;
      final pChannel = 2 * light - q;
      return Color.fromARGB(
        alpha,
        (hueToRgb(pChannel, q, h + 1 / 3) * 255).round(),
        (hueToRgb(pChannel, q, h) * 255).round(),
        (hueToRgb(pChannel, q, h - 1 / 3) * 255).round(),
      );
    }
    return null;
  }

  Component _colorPalette(TuiThemeData theme) {
    final focused = _isFocused('colorPalette');
    return Focusable(
      focused: focused,
      onKeyEvent: (event) {
        const columns = 3;
        var delta = 0;
        if (event.logicalKey == LogicalKey.arrowLeft) delta = -1;
        if (event.logicalKey == LogicalKey.arrowRight) delta = 1;
        if (event.logicalKey == LogicalKey.arrowUp) delta = -columns;
        if (event.logicalKey == LogicalKey.arrowDown) delta = columns;
        if (delta != 0) {
          setState(
            () => _colorIndex =
                (_colorIndex + delta + _swatches.length) % _swatches.length,
          );
          return true;
        }
        if (_activation(event)) {
          final swatch = _swatches[_colorIndex];
          _colorText.text = swatch.hex;
          _colorText.selection = TextSelection.collapsed(
            offset: swatch.hex.length,
          );
          setState(
            () => _status = 'Inserted ${swatch.hex} from ${swatch.name}.',
          );
          return true;
        }
        return false;
      },
      child: _panel(
        theme,
        'colorPalette',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var row = 0; row < 4; row++)
              Row(
                children: [
                  for (var col = 0; col < 3; col++)
                    _swatchCell(theme, row * 3 + col, focused),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Component _swatchCell(TuiThemeData theme, int index, bool paletteFocused) {
    final swatch = _swatches[index];
    final highlighted = paletteFocused && index == _colorIndex;
    return Container(
      width: 14,
      decoration: BoxDecoration(
        color: highlighted && _focusPresentation != FocusPresentation.borderOnly
            ? theme.primary
            : null,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                highlighted ? '>' : ' ',
                style: TextStyle(
                  color: highlighted ? theme.onPrimary : theme.primary,
                ),
              ),
              Text('■', style: TextStyle(color: swatch.color)),
              Expanded(
                child: Text(
                  ' ${swatch.name}',
                  style: TextStyle(
                    color: highlighted ? theme.onPrimary : theme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Text(
            swatch.hex,
            style: TextStyle(
              color: highlighted ? theme.onPrimary : theme.outline,
            ),
          ),
        ],
      ),
    );
  }

  Component _colorPreview(TuiThemeData theme) {
    final parsed = _parseColor(_colorText.text);
    final label = parsed == null
        ? 'invalid color'
        : _colorText.text.trim().toLowerCase();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Preview ', style: TextStyle(color: theme.onBackground)),
            Text(
              '        ',
              style: TextStyle(backgroundColor: parsed ?? theme.error),
            ),
            Expanded(
              child: Text(
                ' $label',
                style: TextStyle(
                  color: parsed == null ? theme.error : theme.onBackground,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        Text(
          ' rgb=${parsed == null ? '—' : '${parsed.red},${parsed.green},${parsed.blue}'}  alpha=${parsed?.alpha ?? '—'}',
          style: TextStyle(
            color: parsed == null ? theme.error : theme.onBackground,
          ),
        ),
      ],
    );
  }

  Component _resetConfirmation(TuiThemeData theme) {
    return Container(
      margin: const EdgeInsets.only(top: 1),
      width: 52,
      decoration: BoxDecoration(
        color: theme.surface,
        border: BoxBorder.all(color: theme.error, style: BoxBorderStyle.bold),
        title: BorderTitle(
          text: 'Confirm reset',
          style: TextStyle(color: theme.error),
        ),
      ),
      padding: const EdgeInsets.all(1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Reset the demo answers? Safe cancel is first and initially focused.',
            style: TextStyle(color: theme.onSurface),
          ),
          Row(
            children: [
              _action(theme, 'modalCancel', 'Keep editing', () {
                setState(() {
                  _confirmingReset = false;
                  _focus = 'reset';
                  _status = 'Reset canceled.';
                });
              }),
              const SizedBox(width: 1),
              _action(theme, 'modalConfirm', 'Confirm reset', () {
                setState(() {
                  _confirmingReset = false;
                  _focus = 'reset';
                  _statusIsError = false;
                  _status =
                      'Demo reset confirmed (state reset is illustrative).';
                });
              }, danger: true),
            ],
          ),
        ],
      ),
    );
  }
}
