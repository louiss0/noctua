import 'ascii_control_border_arrangement.dart';
import 'ascii_frame_glyphs.dart';
import 'ascii_skin.dart';
import 'ascii_theme_profile.dart';
import 'ascii_treatments.dart';

AsciiFrameGlyphs _frame({
  String topLeft = '+',
  String topRight = '+',
  String bottomLeft = '+',
  String bottomRight = '+',
  String horizontal = '-',
  String vertical = '|',
}) {
  return AsciiFrameGlyphs(
    topLeft: topLeft,
    topRight: topRight,
    bottomLeft: bottomLeft,
    bottomRight: bottomRight,
    horizontal: horizontal,
    vertical: vertical,
  );
}

AsciiSkin _skin({
  AsciiFrameGlyphs? controlFrame,
  AsciiFrameGlyphs? focusedControlFrame,
  AsciiFrameGlyphs? shellFrame,
  AsciiFrameGlyphs? focusedShellFrame,
  String horizontalDivider = '-',
  String verticalDivider = '|',
  String focusMarker = '>',
  String radioSelected = '(*)',
  String radioUnselected = '( )',
  String checkboxChecked = '[x]',
  String checkboxUnchecked = '[ ]',
  String selectOpen = '^',
  String selectClosed = 'v',
  String rangeStart = '[',
  String rangeEnd = ']',
  String rangeFill = '=',
  String rangeEmpty = '-',
  String rangeKnob = 'o',
  String? rangeScaleTick = '|',
  String stepperDecrement = '[-]',
  String stepperIncrement = '[+]',
  String progressFilled = '#',
  String progressEmpty = '-',
  String stepDone = '[x]',
  String stepCurrent = '[>]',
  String stepUpcoming = '[ ]',
  String passwordMask = '*',
  String ellipsis = '...',
  String treeBranch = '+-',
  String treeLastBranch = '+-',
  String treeVertical = '|',
  String selectedSwatchMarker = '*',
  String validationMarker = '-',
  String actionPrefix = '[',
  String actionSuffix = ']',
  AsciiControlBorderArrangement controlBorderArrangement =
      AsciiControlBorderArrangement.fullBox,
}) {
  return AsciiSkin(
    controlFrame: controlFrame ?? _frame(),
    focusedControlFrame: focusedControlFrame ?? _frame(horizontal: '='),
    shellFrame: shellFrame ?? _frame(),
    focusedShellFrame: focusedShellFrame ?? _frame(horizontal: '='),
    horizontalDivider: horizontalDivider,
    verticalDivider: verticalDivider,
    focusMarker: focusMarker,
    radioSelected: radioSelected,
    radioUnselected: radioUnselected,
    checkboxChecked: checkboxChecked,
    checkboxUnchecked: checkboxUnchecked,
    selectOpen: selectOpen,
    selectClosed: selectClosed,
    rangeStart: rangeStart,
    rangeEnd: rangeEnd,
    rangeFill: rangeFill,
    rangeEmpty: rangeEmpty,
    rangeKnob: rangeKnob,
    rangeScaleTick: rangeScaleTick,
    stepperDecrement: stepperDecrement,
    stepperIncrement: stepperIncrement,
    progressFilled: progressFilled,
    progressEmpty: progressEmpty,
    stepDone: stepDone,
    stepCurrent: stepCurrent,
    stepUpcoming: stepUpcoming,
    passwordMask: passwordMask,
    ellipsis: ellipsis,
    treeBranch: treeBranch,
    treeLastBranch: treeLastBranch,
    treeVertical: treeVertical,
    selectedSwatchMarker: selectedSwatchMarker,
    validationMarker: validationMarker,
    actionPrefix: actionPrefix,
    actionSuffix: actionSuffix,
    controlBorderArrangement: controlBorderArrangement,
  );
}

/// Immutable catalog of the ten foundational ASCII skins.
///
/// These values are data-driven skin presets only. They do not encode colors,
/// structural form arrangement, or separate component layout systems.
final class AsciiSkins {
  AsciiSkins._();

  /// Baseline strict-ASCII skin using plus corners, `-` rules, `|` rails,
  /// `[x]` checkboxes, `(*)` radios, and bracketed actions.
  static final AsciiSkin classicPlus = AsciiSkin.classicPlus;

  /// Heavy outer `=` rails with lighter inner control rules.
  static final AsciiSkin twinRail = _skin(
    shellFrame: _frame(horizontal: '='),
    focusedShellFrame: _frame(horizontal: '='),
    horizontalDivider: '=',
  );

  /// Slash-shaped corners that suggest softened panel edges.
  static final AsciiSkin softSlash = _skin(
    controlFrame: _frame(
      topLeft: '/',
      topRight: '\\',
      bottomLeft: '\\',
      bottomRight: '/',
    ),
    focusedControlFrame: _frame(
      topLeft: '/',
      topRight: '\\',
      bottomLeft: '\\',
      bottomRight: '/',
      horizontal: '=',
    ),
    shellFrame: _frame(
      topLeft: '/',
      topRight: '\\',
      bottomLeft: '\\',
      bottomRight: '/',
    ),
    focusedShellFrame: _frame(
      topLeft: '/',
      topRight: '\\',
      bottomLeft: '\\',
      bottomRight: '/',
      horizontal: '=',
    ),
  );

  /// Sparse printer-inspired dotted frame treatment.
  static final AsciiSkin dotMatrix = _skin(
    controlFrame: _frame(
      topLeft: '.',
      topRight: '.',
      bottomLeft: "'",
      bottomRight: "'",
      vertical: ':',
    ),
    focusedControlFrame: _frame(
      topLeft: '.',
      topRight: '.',
      bottomLeft: "'",
      bottomRight: "'",
      horizontal: '=',
      vertical: ':',
    ),
    shellFrame: _frame(
      topLeft: '.',
      topRight: '.',
      bottomLeft: "'",
      bottomRight: "'",
      vertical: ':',
    ),
    focusedShellFrame: _frame(
      topLeft: '.',
      topRight: '.',
      bottomLeft: "'",
      bottomRight: "'",
      horizontal: '=',
      vertical: ':',
    ),
    horizontalDivider: '.',
    verticalDivider: ':',
    rangeFill: '.',
    progressFilled: '.',
  );

  /// Heavy hash shell rails around lighter inner controls.
  static final AsciiSkin hashWall = _skin(
    focusedControlFrame: _frame(
      topLeft: '#',
      topRight: '#',
      bottomLeft: '#',
      bottomRight: '#',
      horizontal: '=',
    ),
    shellFrame: _frame(
      topLeft: '#',
      topRight: '#',
      bottomLeft: '#',
      bottomRight: '#',
      horizontal: '=',
      vertical: '#',
    ),
    focusedShellFrame: _frame(
      topLeft: '#',
      topRight: '#',
      bottomLeft: '#',
      bottomRight: '#',
      horizontal: '=',
      vertical: '#',
    ),
    horizontalDivider: '=',
    passwordMask: '#',
    validationMarker: '#',
  );

  /// Star-oriented selection and progress treatment.
  static final AsciiSkin starConsole = _skin(
    focusedControlFrame: _frame(
      topLeft: '*',
      topRight: '*',
      bottomLeft: '*',
      bottomRight: '*',
      horizontal: '=',
    ),
    shellFrame: _frame(
      topLeft: '*',
      topRight: '*',
      bottomLeft: '*',
      bottomRight: '*',
      horizontal: '=',
      vertical: '*',
    ),
    focusedShellFrame: _frame(
      topLeft: '*',
      topRight: '*',
      bottomLeft: '*',
      bottomRight: '*',
      horizontal: '=',
      vertical: '*',
    ),
    horizontalDivider: '=',
    radioSelected: '[*]',
    radioUnselected: '[ ]',
    checkboxChecked: '[*]',
    rangeFill: '*',
    progressFilled: '*',
    stepDone: '[*]',
    selectedSwatchMarker: '**',
    validationMarker: '*',
  );

  /// Bracket-forward frame and doubled-bracket action treatment.
  static final AsciiSkin bracketEngine = _skin(
    shellFrame: _frame(
      topLeft: '[',
      topRight: ']',
      bottomLeft: '[',
      bottomRight: ']',
    ),
    focusedShellFrame: _frame(
      topLeft: '[',
      topRight: ']',
      bottomLeft: '[',
      bottomRight: ']',
      horizontal: '=',
    ),
    stepperDecrement: '[[-]]',
    stepperIncrement: '[[+]]',
    actionPrefix: '[[',
    actionSuffix: ']]',
  );

  /// Vertical pipe-oriented rows and restrained horizontal rules.
  static final AsciiSkin pipeLedger = _skin(
    shellFrame: _frame(
      topLeft: '|',
      topRight: '|',
      bottomLeft: '|',
      bottomRight: '|',
    ),
    focusedShellFrame: _frame(
      topLeft: '|',
      topRight: '|',
      bottomLeft: '|',
      bottomRight: '|',
      horizontal: '=',
    ),
    rangeStart: '|',
    rangeEnd: '|',
    controlBorderArrangement: AsciiControlBorderArrangement.pairedSideRails,
  );

  /// Caret-oriented actions, range delimiters, and focus chrome.
  static final AsciiSkin caretGate = _skin(
    controlFrame: _frame(
      topLeft: '<',
      topRight: '>',
      bottomLeft: '<',
      bottomRight: '>',
    ),
    focusedControlFrame: _frame(
      topLeft: '<',
      topRight: '>',
      bottomLeft: '<',
      bottomRight: '>',
      horizontal: '=',
    ),
    shellFrame: _frame(
      topLeft: '<',
      topRight: '>',
      bottomLeft: '<',
      bottomRight: '>',
      horizontal: '=',
    ),
    focusedShellFrame: _frame(
      topLeft: '<',
      topRight: '>',
      bottomLeft: '<',
      bottomRight: '>',
      horizontal: '=',
    ),
    horizontalDivider: '=',
    rangeStart: '<',
    rangeEnd: '>',
    stepperDecrement: '<',
    stepperIncrement: '>',
    actionPrefix: '<',
    actionSuffix: '>',
  );

  /// Understated blank-oriented treatment with underline-only controls.
  static final AsciiSkin underscoreTypeform = _skin(
    controlFrame: _frame(
      topLeft: ' ',
      topRight: ' ',
      bottomLeft: ' ',
      bottomRight: ' ',
      horizontal: '_',
      vertical: ' ',
    ),
    focusedControlFrame: _frame(
      topLeft: ' ',
      topRight: ' ',
      bottomLeft: ' ',
      bottomRight: ' ',
      horizontal: '_',
      vertical: ' ',
    ),
    shellFrame: _frame(
      topLeft: ' ',
      topRight: ' ',
      bottomLeft: ' ',
      bottomRight: ' ',
      horizontal: '_',
      vertical: ' ',
    ),
    focusedShellFrame: _frame(
      topLeft: ' ',
      topRight: ' ',
      bottomLeft: ' ',
      bottomRight: ' ',
      horizontal: '_',
      vertical: ' ',
    ),
    horizontalDivider: '_',
    verticalDivider: ' ',
    controlBorderArrangement: AsciiControlBorderArrangement.underlineOnly,
  );
}

/// Immutable catalog of named ASCII theme profile presets.
///
/// Every preset is a composition of an ordinary skin plus optional selective
/// component or shell treatment data. Presets are not separate layout systems.
/// Narrow treatment presets use Classic Plus as their neutral ordinary-skin
/// baseline; applications can compose the same treatment with any other
/// [AsciiSkin] explicitly through [AsciiThemeProfile].
final class AsciiThemePresets {
  AsciiThemePresets._();

  /// Profile containing only the Classic Plus foundational skin.
  static final AsciiThemeProfile classicPlus = AsciiThemeProfile(
    skin: AsciiSkins.classicPlus,
  );

  /// Profile containing only the Twin Rail foundational skin.
  static final AsciiThemeProfile twinRail = AsciiThemeProfile(
    skin: AsciiSkins.twinRail,
  );

  /// Profile containing only the Soft Slash foundational skin.
  static final AsciiThemeProfile softSlash = AsciiThemeProfile(
    skin: AsciiSkins.softSlash,
  );

  /// Profile containing only the Dot Matrix foundational skin.
  static final AsciiThemeProfile dotMatrix = AsciiThemeProfile(
    skin: AsciiSkins.dotMatrix,
  );

  /// Profile containing only the Hash Wall foundational skin.
  static final AsciiThemeProfile hashWall = AsciiThemeProfile(
    skin: AsciiSkins.hashWall,
  );

  /// Profile containing only the Star Console foundational skin.
  static final AsciiThemeProfile starConsole = AsciiThemeProfile(
    skin: AsciiSkins.starConsole,
  );

  /// Profile containing only the Bracket Engine foundational skin.
  static final AsciiThemeProfile bracketEngine = AsciiThemeProfile(
    skin: AsciiSkins.bracketEngine,
  );

  /// Profile containing only the Pipe Ledger foundational skin.
  static final AsciiThemeProfile pipeLedger = AsciiThemeProfile(
    skin: AsciiSkins.pipeLedger,
  );

  /// Profile containing only the Caret Gate foundational skin.
  static final AsciiThemeProfile caretGate = AsciiThemeProfile(
    skin: AsciiSkins.caretGate,
  );

  /// Profile containing only the Underscore Typeform foundational skin.
  static final AsciiThemeProfile underscoreTypeform = AsciiThemeProfile(
    skin: AsciiSkins.underscoreTypeform,
  );

  /// Classic Plus plus the Gauge Cluster component treatment.
  static final AsciiThemeProfile gaugeCluster = AsciiThemeProfile(
    skin: AsciiSkins.classicPlus,
    componentTreatments: const [AsciiComponentTreatment.gaugeCluster],
  );

  /// Classic Plus plus the Radio Dial component treatment.
  static final AsciiThemeProfile radioDial = AsciiThemeProfile(
    skin: AsciiSkins.classicPlus,
    componentTreatments: const [AsciiComponentTreatment.radioDial],
  );

  /// Classic Plus plus the Checkbox Matrix component treatment.
  static final AsciiThemeProfile checkboxMatrix = AsciiThemeProfile(
    skin: AsciiSkins.classicPlus,
    componentTreatments: const [AsciiComponentTreatment.checkboxMatrix],
  );

  /// Classic Plus plus the Segment Ledger component treatment.
  static final AsciiThemeProfile segmentLedger = AsciiThemeProfile(
    skin: AsciiSkins.classicPlus,
    componentTreatments: const [AsciiComponentTreatment.segmentLedger],
  );

  /// Classic Plus plus the Path Explorer component treatment.
  static final AsciiThemeProfile pathExplorer = AsciiThemeProfile(
    skin: AsciiSkins.classicPlus,
    componentTreatments: const [AsciiComponentTreatment.pathExplorer],
  );

  /// Classic Plus plus the Swatchboard component treatment.
  static final AsciiThemeProfile swatchboard = AsciiThemeProfile(
    skin: AsciiSkins.classicPlus,
    componentTreatments: const [AsciiComponentTreatment.swatchboard],
  );

  /// Classic Plus plus the Vault Door component treatment.
  static final AsciiThemeProfile vaultDoor = AsciiThemeProfile(
    skin: AsciiSkins.classicPlus,
    componentTreatments: const [AsciiComponentTreatment.vaultDoor],
  );

  /// Classic Plus plus the Suggestion Dock component treatment.
  static final AsciiThemeProfile suggestionDock = AsciiThemeProfile(
    skin: AsciiSkins.classicPlus,
    componentTreatments: const [AsciiComponentTreatment.suggestionDock],
  );

  /// Classic Plus plus the Cockpit Checklist component treatment.
  static final AsciiThemeProfile cockpitChecklist = AsciiThemeProfile(
    skin: AsciiSkins.classicPlus,
    componentTreatments: const [AsciiComponentTreatment.cockpitChecklist],
  );

  /// Classic Plus plus the Calendar Strip component treatment.
  static final AsciiThemeProfile calendarStrip = AsciiThemeProfile(
    skin: AsciiSkins.classicPlus,
    componentTreatments: const [AsciiComponentTreatment.calendarStrip],
  );

  /// Classic Plus plus the Step Rail shell treatment.
  static final AsciiThemeProfile stepRail = AsciiThemeProfile(
    skin: AsciiSkins.classicPlus,
    shellTreatment: AsciiShellTreatment.stepRail,
  );

  /// Classic Plus plus the Breadcrumb Wizard shell treatment.
  static final AsciiThemeProfile breadcrumbWizard = AsciiThemeProfile(
    skin: AsciiSkins.classicPlus,
    shellTreatment: AsciiShellTreatment.breadcrumbWizard,
  );

  /// Classic Plus plus the Milestone Line shell treatment.
  static final AsciiThemeProfile milestoneLine = AsciiThemeProfile(
    skin: AsciiSkins.classicPlus,
    shellTreatment: AsciiShellTreatment.milestoneLine,
  );

  /// Classic Plus plus the Mission Control shell treatment.
  static final AsciiThemeProfile missionControl = AsciiThemeProfile(
    skin: AsciiSkins.classicPlus,
    shellTreatment: AsciiShellTreatment.missionControl,
  );

  /// Classic Plus plus the Packet Tracker shell treatment.
  static final AsciiThemeProfile packetTracker = AsciiThemeProfile(
    skin: AsciiSkins.classicPlus,
    shellTreatment: AsciiShellTreatment.packetTracker,
  );

  /// Classic Plus plus the Pipeline Runner shell treatment.
  static final AsciiThemeProfile pipelineRunner = AsciiThemeProfile(
    skin: AsciiSkins.classicPlus,
    shellTreatment: AsciiShellTreatment.pipelineRunner,
  );

  /// Classic Plus plus the Kanban Console shell treatment.
  static final AsciiThemeProfile kanbanConsole = AsciiThemeProfile(
    skin: AsciiSkins.classicPlus,
    shellTreatment: AsciiShellTreatment.kanbanConsole,
  );

  /// Classic Plus plus the Review Spine shell treatment.
  static final AsciiThemeProfile reviewSpine = AsciiThemeProfile(
    skin: AsciiSkins.classicPlus,
    shellTreatment: AsciiShellTreatment.reviewSpine,
  );

  /// Classic Plus plus the Triage Console shell treatment.
  static final AsciiThemeProfile triageConsole = AsciiThemeProfile(
    skin: AsciiSkins.classicPlus,
    shellTreatment: AsciiShellTreatment.triageConsole,
  );

  /// Classic Plus plus the Night Owl shell treatment.
  static final AsciiThemeProfile nightOwl = AsciiThemeProfile(
    skin: AsciiSkins.classicPlus,
    shellTreatment: AsciiShellTreatment.nightOwl,
  );
}
