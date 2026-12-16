import 'ascii_skin.dart';
import 'ascii_treatments.dart';

/// Immutable composition of one ASCII skin and optional selective treatments.
///
/// A profile contains:
///
/// - exactly one ordinary [AsciiSkin], defaulting to Classic Plus;
/// - zero or more [AsciiComponentTreatment] values; and
/// - zero or one [AsciiShellTreatment].
///
/// The constructor defensively copies component treatments into an
/// unmodifiable list. Duplicate treatments are rejected. Treatments whose
/// [AsciiComponentTreatment.ownedAnatomies] overlap are also rejected with an
/// [ArgumentError] naming both treatments and the contested anatomy, so no
/// renderer has to depend on undocumented treatment ordering.
///
/// Profiles are visual-only configuration. They do not register fields, own
/// state, alter focus order or key ownership, transform answers, change
/// validation contracts, or participate in submission.
///
/// ### Ordinary skin (`skin`)
///
/// ```dart
/// AsciiThemeProfile(skin: AsciiSkins.twinRail)
/// ```
///
/// ### Selective treatments (`componentTreatments`, `shellTreatment`)
///
/// ```dart
/// AsciiThemeProfile(
///   skin: AsciiSkins.classicPlus,
///   componentTreatments: const [
///     AsciiComponentTreatment.pathExplorer,
///     AsciiComponentTreatment.swatchboard,
///   ],
///   shellTreatment: AsciiShellTreatment.triageConsole,
/// )
/// ```
final class AsciiThemeProfile {
  /// Creates a profile after validating treatment uniqueness and ownership.
  factory AsciiThemeProfile({
    AsciiSkin? skin,
    List<AsciiComponentTreatment> componentTreatments = const [],
    AsciiShellTreatment? shellTreatment,
  }) {
    final copiedTreatments = List<AsciiComponentTreatment>.unmodifiable(
      componentTreatments,
    );

    final seenTreatments = <AsciiComponentTreatment>{};
    for (final treatment in copiedTreatments) {
      if (!seenTreatments.add(treatment)) {
        throw ArgumentError.value(
          componentTreatments,
          'componentTreatments',
          'componentTreatments contains duplicate ${treatment.name}; '
              'each ASCII component treatment may appear at most once',
        );
      }
    }

    final anatomyOwners = <AsciiComponentAnatomy, AsciiComponentTreatment>{};
    for (final treatment in copiedTreatments) {
      for (final anatomy in treatment.ownedAnatomies) {
        final existingOwner = anatomyOwners[anatomy];
        if (existingOwner != null) {
          throw ArgumentError.value(
            componentTreatments,
            'componentTreatments',
            'componentTreatments cannot combine ${existingOwner.name} and '
                '${treatment.name}: both own ASCII component anatomy '
                '${anatomy.name}',
          );
        }
        anatomyOwners[anatomy] = treatment;
      }
    }

    return AsciiThemeProfile._(
      skin: skin ?? AsciiSkin.classicPlus,
      componentTreatments: copiedTreatments,
      shellTreatment: shellTreatment,
    );
  }

  AsciiThemeProfile._({
    required this.skin,
    required this.componentTreatments,
    required this.shellTreatment,
  });

  /// The ordinary universal skin used for neutral control and shell chrome.
  final AsciiSkin skin;

  /// Immutable selective component treatments in the order supplied by the
  /// consuming application.
  ///
  /// Ordering is retained as part of the configuration value but is not a
  /// conflict-resolution mechanism: overlapping anatomy is rejected during
  /// construction instead.
  final List<AsciiComponentTreatment> componentTreatments;

  /// Optional selective shell treatment, or null for ordinary shell chrome.
  final AsciiShellTreatment? shellTreatment;

  /// The component treatment that owns [anatomy] in this profile, or null
  /// when no treatment claims it.
  ///
  /// This is the canonical ownership query for field lanes: renderers ask
  /// which treatment owns a visual surface instead of scanning
  /// [componentTreatments] or comparing against one hard-coded treatment.
  /// Because overlapping ownership is rejected during construction, at most
  /// one treatment can own any anatomy.
  AsciiComponentTreatment? treatmentOwning(AsciiComponentAnatomy anatomy) {
    for (final treatment in componentTreatments) {
      if (treatment.ownedAnatomies.contains(anatomy)) {
        return treatment;
      }
    }
    return null;
  }

  /// Whether any component treatment in this profile owns [anatomy].
  bool ownsAnatomy(AsciiComponentAnatomy anatomy) {
    return treatmentOwning(anatomy) != null;
  }

  /// Whether the active shell treatment owns [surface].
  ///
  /// This is the canonical shell-surface ownership query. It returns false
  /// when no shell treatment is composed. Because a profile carries at most
  /// one shell treatment, surface ownership never requires conflict
  /// resolution.
  bool shellTreatmentOwns(AsciiShellSurface surface) {
    return shellTreatment?.ownedSurfaces.contains(surface) ?? false;
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AsciiThemeProfile &&
            other.skin == skin &&
            other.shellTreatment == shellTreatment &&
            _treatmentListsEqual(
              other.componentTreatments,
              componentTreatments,
            );
  }

  @override
  int get hashCode =>
      Object.hash(skin, shellTreatment, Object.hashAll(componentTreatments));

  @override
  String toString() {
    final treatments = componentTreatments.map((value) => value.name).join(',');
    return 'AsciiThemeProfile(skin: $skin, componentTreatments: '
        '[$treatments], shellTreatment: ${shellTreatment?.name})';
  }
}

bool _treatmentListsEqual(
  List<AsciiComponentTreatment> first,
  List<AsciiComponentTreatment> second,
) {
  if (identical(first, second)) {
    return true;
  }
  if (first.length != second.length) {
    return false;
  }
  for (var index = 0; index < first.length; index++) {
    if (first[index] != second[index]) {
      return false;
    }
  }
  return true;
}
