import 'package:nocterm/nocterm.dart';

void main() async {
  await runApp(
    NoctermApp(
      title: 'Multistep Layout Visuals Prototype',
      theme: TuiThemeData.dark,
      child: const MultistepLayoutVisualsPrototype(),
    ),
  );
}

enum FormWidthState { compact, wide, full }

enum DemoPagePosition { first, middle, last }

class LayoutVisualSpec {
  const LayoutVisualSpec(this.name, this.idea);

  final String name;
  final String idea;
}

const _visuals = [
  LayoutVisualSpec(
    'Card shell',
    'A rounded bordered card owns the whole form; its footer is pinned inside the card.',
  ),
  LayoutVisualSpec(
    'Rules minimal',
    'No outer chrome, only horizontal rules separating header, body, and bottom actions.',
  ),
  LayoutVisualSpec(
    'Step rail',
    'A fixed vertical step rail sits beside the step body while actions span the bottom.',
  ),
  LayoutVisualSpec(
    'Summary aside',
    'Fields dominate the left and a progress/summary panel remains visible on the right.',
  ),
  LayoutVisualSpec(
    'Stepper header',
    'A horizontal stepper carries wayfinding at the top and a three-zone toolbar sits below.',
  ),
  LayoutVisualSpec(
    'Sectioned ledger',
    'Grouped bordered sections make the step feel like a structured document.',
  ),
  LayoutVisualSpec(
    'Modal frame',
    'A strong double-bordered dialog treatment makes the wizard feel focused and modal.',
  ),
  LayoutVisualSpec(
    'Inverse bands',
    'High-contrast header and footer bands frame a quiet content area.',
  ),
  LayoutVisualSpec(
    'Adaptive grid',
    'Fields use one column in compact width and two columns in wide or full width.',
  ),
  LayoutVisualSpec(
    'Progress edge',
    'A thin vertical progress edge runs the full height beside otherwise simple content.',
  ),
];

class MultistepLayoutVisualsPrototype extends StatefulComponent {
  const MultistepLayoutVisualsPrototype({super.key});

  @override
  State<MultistepLayoutVisualsPrototype> createState() =>
      _MultistepLayoutVisualsPrototypeState();
}

class _MultistepLayoutVisualsPrototypeState
    extends State<MultistepLayoutVisualsPrototype> {
  var _visualIndex = 0;
  var _widthState = FormWidthState.wide;
  var _pagePosition = DemoPagePosition.middle;

  LayoutVisualSpec get _visual => _visuals[_visualIndex];

  double get _widthFactor => switch (_widthState) {
    FormWidthState.compact => 0.60,
    FormWidthState.wide => 0.80,
    FormWidthState.full => 1.0,
  };

  String get _widthLabel => switch (_widthState) {
    FormWidthState.compact => 'compact 60%',
    FormWidthState.wide => 'wide 80%',
    FormWidthState.full => 'full 100%',
  };

  int get _pageNumber => switch (_pagePosition) {
    DemoPagePosition.first => 1,
    DemoPagePosition.middle => 2,
    DemoPagePosition.last => 3,
  };

  String get _pagePositionLabel => switch (_pagePosition) {
    DemoPagePosition.first => 'first',
    DemoPagePosition.middle => 'middle',
    DemoPagePosition.last => 'last',
  };

  bool get _hasBack => _pagePosition != DemoPagePosition.first;
  bool get _isLast => _pagePosition == DemoPagePosition.last;

  bool _handleKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.arrowRight) {
      setState(() => _visualIndex = (_visualIndex + 1) % _visuals.length);
      return true;
    }
    if (event.logicalKey == LogicalKey.arrowLeft) {
      setState(
        () => _visualIndex =
            (_visualIndex - 1 + _visuals.length) % _visuals.length,
      );
      return true;
    }
    if (event.matches(LogicalKey.keyW, ctrl: false)) {
      setState(
        () => _widthState = FormWidthState.values[(_widthState.index + 1) % 3],
      );
      return true;
    }
    if (event.matches(LogicalKey.keyP, ctrl: false)) {
      setState(
        () => _pagePosition =
            DemoPagePosition.values[(_pagePosition.index + 1) % 3],
      );
      return true;
    }
    if (event.matches(LogicalKey.keyQ, ctrl: true)) {
      shutdownApp();
      return true;
    }
    return false;
  }

  @override
  Component build(BuildContext context) {
    return TuiTheme(
      data: TuiThemeData.catppuccinMocha,
      child: Builder(
        builder: (context) {
          final theme = TuiTheme.of(context);
          return Focusable(
            focused: true,
            onKeyEvent: _handleKey,
            child: Container(
              color: theme.background,
              child: Column(
                children: [
                  _prototypeRibbon(theme),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final formWidth = (constraints.maxWidth * _widthFactor)
                            .floorToDouble();
                        return Align(
                          alignment: Alignment.topCenter,
                          child: SizedBox(
                            width: formWidth,
                            height: constraints.maxHeight,
                            child: _buildVisual(theme),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Component _prototypeRibbon(TuiThemeData theme) {
    return Container(
      width: double.infinity,
      color: theme.surface,
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PROTOTYPE ${_visualIndex + 1}/10 ${_visual.name} • $_widthLabel • '
            'step $_pagePositionLabel • ←/→ visual • W width • P step • Ctrl+Q quit',
            style: TextStyle(
              color: theme.secondary,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            _visual.idea,
            style: _muted(theme),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Component _buildVisual(TuiThemeData theme) {
    return switch (_visualIndex) {
      0 => _cardShell(theme),
      1 => _rulesMinimal(theme),
      2 => _stepRail(theme),
      3 => _summaryAside(theme),
      4 => _stepperHeader(theme),
      5 => _sectionedLedger(theme),
      6 => _modalFrame(theme),
      7 => _inverseBands(theme),
      8 => _adaptiveGrid(theme),
      _ => _progressEdge(theme),
    };
  }

  Component _cardShell(TuiThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(1),
      child: Container(
        decoration: BoxDecoration(
          color: theme.surface,
          border: BoxBorder.all(
            color: theme.outline,
            style: BoxBorderStyle.rounded,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 1),
            _titleRow(theme, 'Create account'),
            Text(
              'Contact details stay inside one calm card.',
              style: _muted(theme),
            ),
            const SizedBox(height: 1),
            Expanded(child: _standardFields(theme)),
            Divider(color: theme.outlineVariant),
            _actionsRow(theme, MainAxisAlignment.end),
            const SizedBox(height: 1),
          ],
        ),
      ),
    );
  }

  Component _rulesMinimal(TuiThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 1),
          Text(
            'Create account',
            style: TextStyle(
              color: theme.onBackground,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text('Step $_pageNumber of 3 • Contact', style: _muted(theme)),
          Divider(color: theme.outline),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 1),
                Expanded(child: _standardFields(theme)),
              ],
            ),
          ),
          Divider(color: theme.outline),
          Row(
            children: [
              if (_hasBack) _backButton(theme),
              const Spacer(),
              _primaryButton(theme),
            ],
          ),
        ],
      ),
    );
  }

  Component _stepRail(TuiThemeData theme) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, top: 1, bottom: 1),
          child: _titleRow(theme, 'Create account'),
        ),
        Expanded(
          child: Row(
            children: [
              SizedBox(
                width: 17,
                height: double.infinity,
                child: Container(
                  decoration: BoxDecoration(
                    color: theme.surface,
                    border: BoxBorder.all(color: theme.outlineVariant),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 1),
                      _railStep(theme, 1, 'Profile'),
                      const SizedBox(height: 1),
                      _railStep(theme, 2, 'Contact'),
                      const SizedBox(height: 1),
                      _railStep(theme, 3, 'Review'),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 1),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Contact', style: _sectionTitle(theme)),
                      const SizedBox(height: 1),
                      Expanded(child: _standardFields(theme)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Divider(color: theme.outlineVariant),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: _actionsRow(theme, MainAxisAlignment.end),
        ),
      ],
    );
  }

  Component _summaryAside(TuiThemeData theme) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, top: 1, bottom: 1),
          child: _titleRow(theme, 'Create account'),
        ),
        Expanded(
          child: Row(
            children: [
              Expanded(
                flex: 7,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Contact', style: _sectionTitle(theme)),
                      const SizedBox(height: 1),
                      Expanded(child: _standardFields(theme)),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 23,
                height: double.infinity,
                child: Container(
                  decoration: BoxDecoration(
                    color: theme.surface,
                    border: BoxBorder.all(
                      color: theme.outlineVariant,
                      style: BoxBorderStyle.rounded,
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 1),
                      Text('SUMMARY', style: _sectionTitle(theme)),
                      const SizedBox(height: 1),
                      Text('Progress', style: _muted(theme)),
                      Text(
                        _progressText(),
                        style: TextStyle(color: theme.primary),
                      ),
                      const SizedBox(height: 1),
                      Text('Captured', style: _muted(theme)),
                      Text(
                        'name  Ada',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'team  Backend',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 1),
                      Text('Remaining', style: _muted(theme)),
                      Text(
                        'contact • review',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 1),
            ],
          ),
        ),
        Divider(color: theme.outlineVariant),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: _actionsRow(theme, MainAxisAlignment.end),
        ),
      ],
    );
  }

  Component _stepperHeader(TuiThemeData theme) {
    return Column(
      children: [
        const SizedBox(height: 1),
        Text(
          'CREATE ACCOUNT',
          style: _sectionTitle(theme),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 1),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _stepperNode(theme, 1, 'Profile'),
            Text(' ─── ', style: _muted(theme)),
            _stepperNode(theme, 2, 'Contact'),
            Text(' ─── ', style: _muted(theme)),
            _stepperNode(theme, 3, 'Review'),
          ],
        ),
        const SizedBox(height: 1),
        Divider(color: theme.outline),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 1),
                Expanded(child: _standardFields(theme)),
              ],
            ),
          ),
        ),
        Container(
          width: double.infinity,
          color: theme.surface,
          padding: const EdgeInsets.symmetric(horizontal: 1),
          child: Row(
            children: [
              if (_hasBack) _backButton(theme) else const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _progressText(),
                  style: TextStyle(color: theme.secondary),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                ),
              ),
              _primaryButton(theme),
            ],
          ),
        ),
      ],
    );
  }

  Component _sectionedLedger(TuiThemeData theme) {
    final sections = _widthState == FormWidthState.compact
        ? Column(
            children: [
              _ledgerSection(theme, '01 Contact', [
                _field(theme, 'email', 'ada@example.com'),
                const SizedBox(height: 1),
                _field(theme, 'phone', '+1 555 123 4567'),
              ]),
              const SizedBox(height: 1),
              _ledgerSection(theme, '02 Preferences', [
                _field(theme, 'contact method', 'email'),
              ]),
            ],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _ledgerSection(theme, '01 Contact', [
                  _field(theme, 'email', 'ada@example.com'),
                  const SizedBox(height: 1),
                  _field(theme, 'phone', '+1 555 123 4567'),
                ]),
              ),
              const SizedBox(width: 1),
              Expanded(
                child: _ledgerSection(theme, '02 Preferences', [
                  _field(theme, 'contact method', 'email'),
                  const SizedBox(height: 1),
                  _field(theme, 'timezone', 'UTC+01'),
                ]),
              ),
            ],
          );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 1),
          _titleRow(theme, 'Registration ledger'),
          Text('Grouped field sets • fixed sequence', style: _muted(theme)),
          const SizedBox(height: 1),
          Expanded(child: sections),
          const SizedBox(height: 1),
          _actionsRow(theme, MainAxisAlignment.center),
          const SizedBox(height: 1),
        ],
      ),
    );
  }

  Component _modalFrame(TuiThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(1),
      child: Container(
        decoration: BoxDecoration(
          color: theme.surface,
          border: BoxBorder.all(
            color: theme.primary,
            style: BoxBorderStyle.double,
          ),
          title: BorderTitle(
            text: ' CREATE ACCOUNT ',
            alignment: TitleAlignment.center,
            style: TextStyle(color: theme.primary, fontWeight: FontWeight.bold),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 1),
            Row(
              children: [
                Expanded(
                  child: Text('Contact details', style: _sectionTitle(theme)),
                ),
                Text('$_pageNumber/3', style: _muted(theme)),
              ],
            ),
            Divider(color: theme.outlineVariant, style: DividerStyle.double),
            Expanded(child: _standardFields(theme)),
            Divider(color: theme.outlineVariant, style: DividerStyle.double),
            _actionsRow(theme, MainAxisAlignment.center),
            const SizedBox(height: 1),
          ],
        ),
      ),
    );
  }

  Component _inverseBands(TuiThemeData theme) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          color: theme.primary,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'CREATE ACCOUNT',
                  style: TextStyle(
                    color: theme.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text('$_pageNumber/3', style: TextStyle(color: theme.onPrimary)),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 2),
                Text('Contact', style: _sectionTitle(theme)),
                const SizedBox(height: 1),
                Expanded(child: _standardFields(theme)),
              ],
            ),
          ),
        ),
        Container(
          width: double.infinity,
          color: theme.surface,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              if (_hasBack) _backButton(theme),
              const Spacer(),
              Text(_progressText(), style: _muted(theme)),
              const Spacer(),
              _primaryButton(theme),
            ],
          ),
        ),
      ],
    );
  }

  Component _adaptiveGrid(TuiThemeData theme) {
    final compact = _widthState == FormWidthState.compact;
    final fields = compact
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _field(theme, 'email', 'ada@example.com'),
              const SizedBox(height: 1),
              _field(theme, 'phone', '+1 555 123 4567'),
              const SizedBox(height: 1),
              _field(theme, 'timezone', 'UTC+01'),
              const SizedBox(height: 1),
              _field(theme, 'contact method', 'email'),
            ],
          )
        : Column(
            children: [
              Row(
                children: [
                  Expanded(child: _field(theme, 'email', 'ada@example.com')),
                  const SizedBox(width: 2),
                  Expanded(child: _field(theme, 'phone', '+1 555 123 4567')),
                ],
              ),
              const SizedBox(height: 1),
              Row(
                children: [
                  Expanded(child: _field(theme, 'timezone', 'UTC+01')),
                  const SizedBox(width: 2),
                  Expanded(child: _field(theme, 'contact method', 'email')),
                ],
              ),
              const SizedBox(height: 2),
              Align(
                alignment: Alignment.topLeft,
                child: _field(theme, 'delivery notes', 'weekdays after 14:00'),
              ),
            ],
          );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 1),
          _titleRow(theme, 'Adaptive contact grid'),
          Text(
            compact ? 'compact: one column' : 'wide/full: two columns',
            style: _muted(theme),
          ),
          const SizedBox(height: 1),
          Expanded(child: fields),
          Divider(color: theme.outlineVariant),
          _actionsRow(theme, MainAxisAlignment.center),
        ],
      ),
    );
  }

  Component _progressEdge(TuiThemeData theme) {
    final completeFlex = _pageNumber;
    final remainingFlex = 3 - _pageNumber;
    return Row(
      children: [
        SizedBox(
          width: 2,
          height: double.infinity,
          child: Column(
            children: [
              Expanded(
                flex: completeFlex,
                child: Container(width: 2, color: theme.primary),
              ),
              Expanded(
                flex: remainingFlex == 0 ? 1 : remainingFlex,
                child: Container(
                  width: 2,
                  color: remainingFlex == 0
                      ? theme.primary
                      : theme.outlineVariant,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(left: 2, right: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 1),
                Text('Contact', style: _sectionTitle(theme)),
                Text(
                  'The edge is the only persistent progress ornament.',
                  style: _muted(theme),
                ),
                const SizedBox(height: 1),
                Expanded(child: _standardFields(theme)),
                _actionsRow(theme, MainAxisAlignment.end),
                const SizedBox(height: 1),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Component _standardFields(TuiThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _field(theme, 'email', 'ada@example.com'),
        const SizedBox(height: 1),
        _field(theme, 'phone', '+1 555 123 4567'),
        const SizedBox(height: 1),
        _field(theme, 'notes', 'Prefer email during business hours', height: 5),
      ],
    );
  }

  Component _field(
    TuiThemeData theme,
    String label,
    String value, {
    double height = 3,
  }) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: theme.secondary)),
          Container(
            width: double.infinity,
            height: height,
            decoration: BoxDecoration(
              color: theme.surface,
              border: BoxBorder.all(
                color: theme.outlineVariant,
                style: BoxBorderStyle.rounded,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 1),
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(color: theme.onSurface),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Component _ledgerSection(
    TuiThemeData theme,
    String title,
    List<Component> children,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        border: BoxBorder.all(color: theme.outlineVariant),
        title: BorderTitle(
          text: ' $title ',
          style: TextStyle(color: theme.primary),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 1),
          ...children,
          const SizedBox(height: 1),
        ],
      ),
    );
  }

  Component _titleRow(TuiThemeData theme, String title) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(color: theme.primary, fontWeight: FontWeight.bold),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Text('Step $_pageNumber/3', style: _muted(theme)),
      ],
    );
  }

  Component _railStep(TuiThemeData theme, int step, String label) {
    final active = step == _pageNumber;
    final complete = step < _pageNumber;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          active
              ? '● $step'
              : complete
              ? '✓ $step'
              : '○ $step',
          style: TextStyle(
            color: active
                ? theme.primary
                : complete
                ? theme.success
                : theme.outline,
            fontWeight: active ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          label,
          style: TextStyle(color: active ? theme.onSurface : theme.outline),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Component _stepperNode(TuiThemeData theme, int step, String label) {
    final active = step == _pageNumber;
    final complete = step < _pageNumber;
    final color = active
        ? theme.primary
        : complete
        ? theme.success
        : theme.outline;
    return Container(
      decoration: BoxDecoration(
        color: active ? theme.primary : theme.surface,
        border: BoxBorder.all(color: color, style: BoxBorderStyle.rounded),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Text(
        '$step $label',
        style: TextStyle(
          color: active ? theme.onPrimary : color,
          fontWeight: active ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }

  Component _actionsRow(TuiThemeData theme, MainAxisAlignment alignment) {
    return Row(
      mainAxisAlignment: alignment,
      children: [
        if (_hasBack) ...[_backButton(theme), const SizedBox(width: 1)],
        _primaryButton(theme),
      ],
    );
  }

  Component _backButton(TuiThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        border: BoxBorder.all(
          color: theme.outline,
          style: BoxBorderStyle.rounded,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Text('< Back', style: TextStyle(color: theme.onSurface)),
    );
  }

  Component _primaryButton(TuiThemeData theme) {
    final label = _isLast ? 'Submit' : 'Next >';
    return Container(
      decoration: BoxDecoration(
        color: theme.primary,
        border: BoxBorder.all(color: theme.primary, style: BoxBorderStyle.bold),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Text(
        label,
        style: TextStyle(color: theme.onPrimary, fontWeight: FontWeight.bold),
      ),
    );
  }

  String _progressText() {
    final filled = '█' * _pageNumber;
    final empty = '░' * (3 - _pageNumber);
    return '$filled$empty $_pageNumber/3';
  }

  TextStyle _muted(TuiThemeData theme) => TextStyle(color: theme.outline);

  TextStyle _sectionTitle(TuiThemeData theme) =>
      TextStyle(color: theme.primary, fontWeight: FontWeight.bold);
}
