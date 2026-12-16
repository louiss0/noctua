import 'ascii_control_border_arrangement.dart';
import 'ascii_frame_glyphs.dart';
import 'ascii_validation.dart';

AsciiFrameGlyphs _plusFrame({String horizontal = '-'}) {
  return AsciiFrameGlyphs(
    topLeft: '+',
    topRight: '+',
    bottomLeft: '+',
    bottomRight: '+',
    horizontal: horizontal,
    vertical: '|',
  );
}

/// Immutable printable-ASCII glyph and control-border data for Noctua chrome.
///
/// An ASCII skin is data only: it carries no color palette, no structural
/// form arrangement, and no component-specific layout implementation. Colors
/// continue to come from the ambient color theme, while structural themes
/// continue to own arrangement.
///
/// Every string is validated at construction time. Unicode characters and
/// ASCII control characters are rejected. Repeated edge, divider, fill,
/// progress, focus, selector, and mask glyphs must be exactly
/// one printable ASCII terminal cell; fixed markers and delimiters may be
/// longer but must be non-empty.
///
/// The separate control and shell frame roles allow catalog skins such as
/// Twin Rail and Hash Wall to use heavy outer shell rules while retaining
/// lighter inner control frames. Focused variants are explicit rather than
/// inferred.
///
/// ### Custom skin
///
/// Most applications start with [AsciiSkin.classicPlus] or a catalog value
/// from `AsciiSkins`. Construct a complete skin directly when every glyph
/// role needs host control. This example uses every constructor parameter:
///
/// ```dart
/// final box = AsciiFrameGlyphs(
///   topLeft: '+',
///   topRight: '+',
///   bottomLeft: '+',
///   bottomRight: '+',
///   horizontal: '-',
///   vertical: '|',
/// );
/// final focusedBox = AsciiFrameGlyphs(
///   topLeft: '+',
///   topRight: '+',
///   bottomLeft: '+',
///   bottomRight: '+',
///   horizontal: '=',
///   vertical: '|',
/// );
///
/// final skin = AsciiSkin(
///   controlFrame: box,
///   focusedControlFrame: focusedBox,
///   shellFrame: box,
///   focusedShellFrame: focusedBox,
///   horizontalDivider: '-',
///   verticalDivider: '|',
///   focusMarker: '>',
///   radioSelected: '(*)',
///   radioUnselected: '( )',
///   checkboxChecked: '[x]',
///   checkboxUnchecked: '[ ]',
///   selectOpen: '^',
///   selectClosed: 'v',
///   rangeStart: '[',
///   rangeEnd: ']',
///   rangeFill: '=',
///   rangeEmpty: '-',
///   rangeKnob: 'o',
///   rangeScaleTick: '|',
///   stepperDecrement: '[-]',
///   stepperIncrement: '[+]',
///   progressFilled: '#',
///   progressEmpty: '-',
///   stepDone: '[x]',
///   stepCurrent: '[>]',
///   stepUpcoming: '[ ]',
///   passwordMask: '*',
///   ellipsis: '...',
///   treeBranch: '+-',
///   treeLastBranch: '+-',
///   selectedSwatchMarker: '*',
///   validationMarker: '-',
///   actionPrefix: '[',
///   actionSuffix: ']',
///   controlBorderArrangement: AsciiControlBorderArrangement.fullBox,
/// );
/// ```
final class AsciiSkin {
  /// Creates an ASCII skin after validating every glyph token.
  ///
  /// Throws [ArgumentError] immediately when any token violates its
  /// printable-ASCII, non-empty, or single-cell rule.
  AsciiSkin({
    required this.controlFrame,
    required this.focusedControlFrame,
    required this.shellFrame,
    required this.focusedShellFrame,
    required String horizontalDivider,
    required String verticalDivider,
    required String focusMarker,
    required String radioSelected,
    required String radioUnselected,
    required String checkboxChecked,
    required String checkboxUnchecked,
    required String selectOpen,
    required String selectClosed,
    required String rangeStart,
    required String rangeEnd,
    required String rangeFill,
    required String rangeEmpty,
    required String rangeKnob,
    String? rangeScaleTick,
    required String stepperDecrement,
    required String stepperIncrement,
    required String progressFilled,
    required String progressEmpty,
    required String stepDone,
    required String stepCurrent,
    required String stepUpcoming,
    required String passwordMask,
    required String ellipsis,
    required String treeBranch,
    required String treeLastBranch,
    required String selectedSwatchMarker,
    required String validationMarker,
    required String actionPrefix,
    required String actionSuffix,
    required this.controlBorderArrangement,
  }) : horizontalDivider = validateAsciiGlyphToken(
         horizontalDivider,
         role: 'horizontalDivider',
         singleCell: true,
       ),
       verticalDivider = validateAsciiGlyphToken(
         verticalDivider,
         role: 'verticalDivider',
         singleCell: true,
       ),
       focusMarker = validateAsciiGlyphToken(
         focusMarker,
         role: 'focusMarker',
         singleCell: true,
       ),
       radioSelected = validateAsciiGlyphToken(
         radioSelected,
         role: 'radioSelected',
       ),
       radioUnselected = validateAsciiGlyphToken(
         radioUnselected,
         role: 'radioUnselected',
       ),
       checkboxChecked = validateAsciiGlyphToken(
         checkboxChecked,
         role: 'checkboxChecked',
       ),
       checkboxUnchecked = validateAsciiGlyphToken(
         checkboxUnchecked,
         role: 'checkboxUnchecked',
       ),
       selectOpen = validateAsciiGlyphToken(
         selectOpen,
         role: 'selectOpen',
         singleCell: true,
       ),
       selectClosed = validateAsciiGlyphToken(
         selectClosed,
         role: 'selectClosed',
         singleCell: true,
       ),
       rangeStart = validateAsciiGlyphToken(rangeStart, role: 'rangeStart'),
       rangeEnd = validateAsciiGlyphToken(rangeEnd, role: 'rangeEnd'),
       rangeFill = validateAsciiGlyphToken(
         rangeFill,
         role: 'rangeFill',
         singleCell: true,
       ),
       rangeEmpty = validateAsciiGlyphToken(
         rangeEmpty,
         role: 'rangeEmpty',
         singleCell: true,
       ),
       rangeKnob = validateAsciiGlyphToken(
         rangeKnob,
         role: 'rangeKnob',
         singleCell: true,
       ),
       rangeScaleTick = rangeScaleTick == null
           ? null
           : validateAsciiGlyphToken(
               rangeScaleTick,
               role: 'rangeScaleTick',
               singleCell: true,
             ),
       stepperDecrement = validateAsciiGlyphToken(
         stepperDecrement,
         role: 'stepperDecrement',
       ),
       stepperIncrement = validateAsciiGlyphToken(
         stepperIncrement,
         role: 'stepperIncrement',
       ),
       progressFilled = validateAsciiGlyphToken(
         progressFilled,
         role: 'progressFilled',
         singleCell: true,
       ),
       progressEmpty = validateAsciiGlyphToken(
         progressEmpty,
         role: 'progressEmpty',
         singleCell: true,
       ),
       stepDone = validateAsciiGlyphToken(stepDone, role: 'stepDone'),
       stepCurrent = validateAsciiGlyphToken(stepCurrent, role: 'stepCurrent'),
       stepUpcoming = validateAsciiGlyphToken(
         stepUpcoming,
         role: 'stepUpcoming',
       ),
       passwordMask = validateAsciiGlyphToken(
         passwordMask,
         role: 'passwordMask',
         singleCell: true,
       ),
       ellipsis = validateAsciiGlyphToken(ellipsis, role: 'ellipsis'),
       treeBranch = validateAsciiGlyphToken(treeBranch, role: 'treeBranch'),
       treeLastBranch = validateAsciiGlyphToken(
         treeLastBranch,
         role: 'treeLastBranch',
       ),
       selectedSwatchMarker = validateAsciiGlyphToken(
         selectedSwatchMarker,
         role: 'selectedSwatchMarker',
       ),
       validationMarker = validateAsciiGlyphToken(
         validationMarker,
         role: 'validationMarker',
       ),
       actionPrefix = validateAsciiGlyphToken(
         actionPrefix,
         role: 'actionPrefix',
       ),
       actionSuffix = validateAsciiGlyphToken(
         actionSuffix,
         role: 'actionSuffix',
       );

  /// The neutral Classic Plus fallback skin.
  ///
  /// [AsciiThemeProfile] uses this value when no ordinary skin is supplied.
  /// Component and shell treatment presets also use it as their neutral
  /// baseline unless an application explicitly composes a different skin.
  static final AsciiSkin classicPlus = AsciiSkin(
    controlFrame: _plusFrame(),
    focusedControlFrame: _plusFrame(horizontal: '='),
    shellFrame: _plusFrame(),
    focusedShellFrame: _plusFrame(horizontal: '='),
    horizontalDivider: '-',
    verticalDivider: '|',
    focusMarker: '>',
    radioSelected: '(*)',
    radioUnselected: '( )',
    checkboxChecked: '[x]',
    checkboxUnchecked: '[ ]',
    selectOpen: '^',
    selectClosed: 'v',
    rangeStart: '[',
    rangeEnd: ']',
    rangeFill: '=',
    rangeEmpty: '-',
    rangeKnob: 'o',
    rangeScaleTick: '|',
    stepperDecrement: '[-]',
    stepperIncrement: '[+]',
    progressFilled: '#',
    progressEmpty: '-',
    stepDone: '[x]',
    stepCurrent: '[>]',
    stepUpcoming: '[ ]',
    passwordMask: '*',
    ellipsis: '...',
    treeBranch: '+-',
    treeLastBranch: '+-',
    selectedSwatchMarker: '*',
    validationMarker: '-',
    actionPrefix: '[',
    actionSuffix: ']',
    controlBorderArrangement: AsciiControlBorderArrangement.fullBox,
  );

  /// Frame glyphs for ordinary control chrome.
  final AsciiFrameGlyphs controlFrame;

  /// Frame glyphs for focused control chrome.
  final AsciiFrameGlyphs focusedControlFrame;

  /// Frame glyphs for outer shell chrome.
  final AsciiFrameGlyphs shellFrame;

  /// Frame glyphs for emphasized or focused shell chrome.
  final AsciiFrameGlyphs focusedShellFrame;

  /// Repeated glyph for horizontal divider chrome.
  final String horizontalDivider;

  /// Repeated glyph for vertical divider chrome.
  final String verticalDivider;

  /// Single-cell marker identifying the focused label or row.
  final String focusMarker;

  /// Marker for a selected radio option.
  final String radioSelected;

  /// Marker for an unselected radio option.
  final String radioUnselected;

  /// Marker for a checked checkbox.
  final String checkboxChecked;

  /// Marker for an unchecked checkbox.
  final String checkboxUnchecked;

  /// Single-cell indicator for an open compact select.
  final String selectOpen;

  /// Single-cell indicator for a closed compact select.
  final String selectClosed;

  /// Opening delimiter for a range track.
  final String rangeStart;

  /// Closing delimiter for a range track.
  final String rangeEnd;

  /// Single-cell glyph for the filled part of a range track.
  final String rangeFill;

  /// Single-cell glyph for the empty part of a range track.
  final String rangeEmpty;

  /// Single-cell glyph for a range knob or position indicator.
  final String rangeKnob;

  /// Optional single-cell glyph for range scale ticks.
  final String? rangeScaleTick;

  /// Delimiter or label used for a stepper decrement affordance.
  final String stepperDecrement;

  /// Delimiter or label used for a stepper increment affordance.
  final String stepperIncrement;

  /// Single-cell glyph for completed progress.
  final String progressFilled;

  /// Single-cell glyph for incomplete progress.
  final String progressEmpty;

  /// Marker for a completed paginated step.
  final String stepDone;

  /// Marker for the current paginated step.
  final String stepCurrent;

  /// Marker for an upcoming paginated step.
  final String stepUpcoming;

  /// Single-cell mask for password and sensitive-value chrome.
  final String passwordMask;

  /// ASCII continuation or truncation marker, normally `...`.
  final String ellipsis;

  /// Glyph prefix for a non-final tree branch.
  final String treeBranch;

  /// Glyph prefix for a final tree branch.
  final String treeLastBranch;

  /// Marker for the selected color swatch.
  final String selectedSwatchMarker;

  /// Marker for a validation issue row.
  final String validationMarker;

  /// Prefix placed around an action label.
  final String actionPrefix;

  /// Suffix placed around an action label.
  final String actionSuffix;

  /// Border arrangement used around individual controls.
  final AsciiControlBorderArrangement controlBorderArrangement;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AsciiSkin &&
            other.controlFrame == controlFrame &&
            other.focusedControlFrame == focusedControlFrame &&
            other.shellFrame == shellFrame &&
            other.focusedShellFrame == focusedShellFrame &&
            other.horizontalDivider == horizontalDivider &&
            other.verticalDivider == verticalDivider &&
            other.focusMarker == focusMarker &&
            other.radioSelected == radioSelected &&
            other.radioUnselected == radioUnselected &&
            other.checkboxChecked == checkboxChecked &&
            other.checkboxUnchecked == checkboxUnchecked &&
            other.selectOpen == selectOpen &&
            other.selectClosed == selectClosed &&
            other.rangeStart == rangeStart &&
            other.rangeEnd == rangeEnd &&
            other.rangeFill == rangeFill &&
            other.rangeEmpty == rangeEmpty &&
            other.rangeKnob == rangeKnob &&
            other.rangeScaleTick == rangeScaleTick &&
            other.stepperDecrement == stepperDecrement &&
            other.stepperIncrement == stepperIncrement &&
            other.progressFilled == progressFilled &&
            other.progressEmpty == progressEmpty &&
            other.stepDone == stepDone &&
            other.stepCurrent == stepCurrent &&
            other.stepUpcoming == stepUpcoming &&
            other.passwordMask == passwordMask &&
            other.ellipsis == ellipsis &&
            other.treeBranch == treeBranch &&
            other.treeLastBranch == treeLastBranch &&
            other.selectedSwatchMarker == selectedSwatchMarker &&
            other.validationMarker == validationMarker &&
            other.actionPrefix == actionPrefix &&
            other.actionSuffix == actionSuffix &&
            other.controlBorderArrangement == controlBorderArrangement;
  }

  @override
  int get hashCode => Object.hashAll([
    controlFrame,
    focusedControlFrame,
    shellFrame,
    focusedShellFrame,
    horizontalDivider,
    verticalDivider,
    focusMarker,
    radioSelected,
    radioUnselected,
    checkboxChecked,
    checkboxUnchecked,
    selectOpen,
    selectClosed,
    rangeStart,
    rangeEnd,
    rangeFill,
    rangeEmpty,
    rangeKnob,
    rangeScaleTick,
    stepperDecrement,
    stepperIncrement,
    progressFilled,
    progressEmpty,
    stepDone,
    stepCurrent,
    stepUpcoming,
    passwordMask,
    ellipsis,
    treeBranch,
    treeLastBranch,
    selectedSwatchMarker,
    validationMarker,
    actionPrefix,
    actionSuffix,
    controlBorderArrangement,
  ]);

  @override
  String toString() {
    return 'AsciiSkin(controlBorderArrangement: $controlBorderArrangement, '
        'actionPrefix: $actionPrefix, actionSuffix: $actionSuffix)';
  }
}
