import 'package:nocterm/nocterm.dart';

import 'ascii_theme_profile.dart';

/// Inherited composition seam for ASCII visual theming.
///
/// Wrap an application, form, field-set body, or smaller subtree in an
/// [AsciiThemeScope] to make its immutable [AsciiThemeProfile] available to
/// descendant field components, form shells, review surfaces, validation
/// feedback, and submission workflow chrome. The nearest scope wins, so a
/// nested scope overrides an outer profile only for its own subtree.
///
/// When no scope exists, [maybeOf] returns null and Noctua remains in the
/// existing Unicode compatibility rendering mode.
///
/// This boundary is strictly visual-only. The scope does not register fields,
/// own or copy field state, alter focus order, capture keys, transform user
/// text or answers, change validation contracts, participate in submission,
/// or alter structural target semantics. Ambient color themes remain the only
/// source of colors, and structural themes remain arrangement choices.
///
/// ### Basic usage
///
/// ```dart
/// AsciiThemeScope(
///   profile: AsciiThemePresets.classicPlus,
///   child: SingleForm(
///     onSuccess: handleSubmit,
///     children: const [TextInput(label: 'name')],
///   ),
/// )
/// ```
class AsciiThemeScope extends InheritedComponent {
  /// Creates an inherited ASCII theme scope.
  const AsciiThemeScope({
    super.key,
    required this.profile,
    required super.child,
  });

  /// Immutable ASCII visual profile exposed to descendants.
  final AsciiThemeProfile profile;

  /// Returns the profile of the nearest enclosing [AsciiThemeScope], or null
  /// in compatibility mode when no scope exists.
  static AsciiThemeProfile? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedComponentOfExactType<AsciiThemeScope>()
        ?.profile;
  }

  /// Returns the profile of the nearest enclosing [AsciiThemeScope].
  ///
  /// Throws a [StateError] when no scope exists. Use [maybeOf] when
  /// compatibility mode is supported.
  static AsciiThemeProfile of(BuildContext context) {
    final profile = maybeOf(context);
    if (profile == null) {
      throw StateError('No AsciiThemeScope found in the component tree');
    }
    return profile;
  }

  @override
  bool updateShouldNotify(AsciiThemeScope oldComponent) {
    return profile != oldComponent.profile;
  }
}
