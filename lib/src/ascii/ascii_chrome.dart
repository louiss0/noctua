import 'package:nocterm/nocterm.dart';

import 'ascii_control_border_arrangement.dart';
import 'ascii_frame_renderer.dart';
import 'ascii_rule_renderer.dart';
import 'ascii_skin.dart';
import 'ascii_theme_profile.dart';
import 'ascii_theme_scope.dart';
import 'ascii_treatments.dart';

/// Shared internal resolution and rendering seam for ASCII chrome.
///
/// Later field, form, review, validation, and workflow lanes should resolve
/// one [AsciiChrome] with [AsciiChrome.maybeOf] and use its frame, rule, and
/// glyph-formatting methods rather than reading individual skin fields or
/// repeating scope conditionals. A null result means Unicode compatibility
/// mode: callers must return their pre-ASCII component or punctuation exactly.
final class AsciiChrome {
  AsciiChrome._({required this.profile, required this.theme});

  /// The nearest active ASCII profile.
  final AsciiThemeProfile profile;

  /// The ambient color theme. ASCII configuration never supplies colors.
  ///
  /// [TuiThemeData] and the ASCII profile deliberately travel together here
  /// rather than being merged into one object: they are independent
  /// composition axes (the spec requires ASCII profiles to carry no palette
  /// and structural/color themes to carry no glyphs). Most renderers need
  /// exactly one of the two; the pairing exists because a small number of
  /// treatment renderers legitimately need both axes at the same surface,
  /// and a single resolution keeps the compatibility-mode null check in one
  /// place instead of duplicating it at every call site.
  final TuiThemeData theme;

  /// The ordinary skin used by neutral chrome and unsupported treatments.
  AsciiSkin get skin => profile.skin;

  /// The component treatment that owns [anatomy] in the active profile, or
  /// null when no treatment claims it. See
  /// [AsciiThemeProfile.treatmentOwning].
  AsciiComponentTreatment? treatmentOwning(AsciiComponentAnatomy anatomy) {
    return profile.treatmentOwning(anatomy);
  }

  /// Whether any component treatment in the active profile owns [anatomy].
  bool ownsAnatomy(AsciiComponentAnatomy anatomy) {
    return profile.ownsAnatomy(anatomy);
  }

  /// Whether the active shell treatment owns [surface]. See
  /// [AsciiThemeProfile.shellTreatmentOwns].
  bool shellTreatmentOwns(AsciiShellSurface surface) {
    return profile.shellTreatmentOwns(surface);
  }

  /// Resolves the nearest scope and ambient theme, or null in compatibility
  /// mode when no [AsciiThemeScope] exists.
  static AsciiChrome? maybeOf(BuildContext context) {
    final profile = AsciiThemeScope.maybeOf(context);
    if (profile == null) return null;
    return AsciiChrome._(profile: profile, theme: TuiTheme.of(context));
  }

  /// Returns the active skin, or null in compatibility mode.
  static AsciiSkin? skinOf(BuildContext context) {
    return AsciiThemeScope.maybeOf(context)?.skin;
  }

  /// Skin-routed field focus marker with the compatibility `>` fallback.
  static String focusMarker(BuildContext context) {
    return skinOf(context)?.focusMarker ?? '>';
  }

  /// Skin-routed action delimiters with the compatibility bracket fallback.
  ///
  /// The label itself is host- or user-supplied text and is never rewritten.
  static String actionLabel(BuildContext context, String label) {
    final skin = skinOf(context);
    final prefix = skin?.actionPrefix ?? '[';
    final suffix = skin?.actionSuffix ?? ']';
    return '$prefix $label $suffix';
  }

  /// Selects ASCII-safe punctuation for Noctua-owned generated text.
  ///
  /// This helper is only for library-owned punctuation. User labels, values,
  /// descriptions, paths, options, and help content must be passed through
  /// unchanged rather than routed through this method.
  static String generatedText(
    BuildContext context, {
    required String compatibility,
    required String ascii,
  }) {
    return skinOf(context) == null ? compatibility : ascii;
  }

  /// Builds a control frame using the skin's control arrangement.
  ///
  /// The default color policy mirrors the existing control chrome: primary
  /// while focused and outlineVariant otherwise. Callers may override colors
  /// when a semantic surface requires a different ambient role.
  Component controlFrame({
    bool focused = false,
    Component? child,
    double? width,
    double? height,
    bool expandWidth = false,
    EdgeInsets padding = EdgeInsets.zero,
    Color? color,
    Color? backgroundColor,
    AsciiControlBorderArrangement? arrangement,
    String? title,
    TitleAlignment titleAlignment = TitleAlignment.left,
    TextStyle? titleStyle,
  }) {
    return AsciiFrameRenderer(
      glyphs: focused ? skin.focusedControlFrame : skin.controlFrame,
      arrangement: arrangement ?? skin.controlBorderArrangement,
      color: color ?? (focused ? theme.primary : theme.outlineVariant),
      backgroundColor: backgroundColor,
      padding: padding,
      width: width,
      height: height,
      expandWidth: expandWidth,
      title: title,
      titleAlignment: titleAlignment,
      titleStyle: titleStyle,
      ellipsis: skin.ellipsis,
      child: child,
    );
  }

  /// Builds shell chrome using the skin's shell frame glyphs.
  ///
  /// Shell frames default to a full box because
  /// [AsciiSkin.controlBorderArrangement] is control-specific. A shell lane
  /// can still choose a narrower arrangement explicitly when its structural
  /// surface honestly calls for one.
  Component shellFrame({
    bool emphasized = false,
    Component? child,
    double? width,
    double? height,
    bool expandWidth = false,
    EdgeInsets padding = EdgeInsets.zero,
    Color? color,
    Color? backgroundColor,
    AsciiControlBorderArrangement arrangement =
        AsciiControlBorderArrangement.fullBox,
    String? title,
    TitleAlignment titleAlignment = TitleAlignment.left,
    TextStyle? titleStyle,
  }) {
    return AsciiFrameRenderer(
      glyphs: emphasized ? skin.focusedShellFrame : skin.shellFrame,
      arrangement: arrangement,
      color: color ?? (emphasized ? theme.primary : theme.outline),
      backgroundColor: backgroundColor,
      padding: padding,
      width: width,
      height: height,
      expandWidth: expandWidth,
      title: title,
      titleAlignment: titleAlignment,
      titleStyle: titleStyle,
      ellipsis: skin.ellipsis,
      child: child,
    );
  }

  /// Builds a horizontal divider/rule using the active skin.
  ///
  /// Endpoint joints are explicit composition hooks for corners and tee-like
  /// junctions. The renderer never invokes Nocterm's Unicode box-line merge.
  Component horizontalRule({
    double? width,
    Color? color,
    String? label,
    TitleAlignment labelAlignment = TitleAlignment.left,
    String? leadingJoint,
    String? trailingJoint,
    Map<int, String>? joints,
  }) {
    return AsciiRuleRenderer(
      glyph: skin.horizontalDivider,
      color: color ?? theme.outline,
      width: width,
      label: label,
      labelAlignment: labelAlignment,
      ellipsis: skin.ellipsis,
      leadingJoint: leadingJoint,
      trailingJoint: trailingJoint,
      joints: joints,
    );
  }

  /// Builds a vertical divider/rule using the active skin.
  Component verticalRule({
    double? height,
    Color? color,
    String? leadingJoint,
    String? trailingJoint,
  }) {
    return AsciiRuleRenderer(
      glyph: skin.verticalDivider,
      color: color ?? theme.outline,
      direction: Axis.vertical,
      height: height,
      leadingJoint: leadingJoint,
      trailingJoint: trailingJoint,
    );
  }
}

/// Selects the shell horizontal divider for the current rendering mode.
///
/// Compatibility mode (null [chrome]) keeps the exact Nocterm [Divider],
/// including the modal double-rule style when [doubleRule] is set. ASCII
/// mode renders the skin's strict-ASCII rule instead. Centralizing this
/// choice keeps the two modes visually exact without repeating the same
/// fallback conditional at every shell surface.
Component asciiShellDivider(
  AsciiChrome? chrome, {
  required Color color,
  bool doubleRule = false,
}) {
  if (chrome == null) {
    return doubleRule
        ? Divider(color: color, style: DividerStyle.double)
        : Divider(color: color);
  }
  return chrome.horizontalRule(color: color);
}
