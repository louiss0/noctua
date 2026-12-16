import 'ascii_validation.dart';

/// Immutable single-cell glyphs used to draw one ASCII frame role.
///
/// Every token must be exactly one printable ASCII character (U+0020 through
/// U+007E). Spaces are valid when a frame role intentionally leaves part of
/// the visual surface blank. Frame glyphs carry no color and no arrangement
/// behavior; [AsciiControlBorderArrangement] and the frame consumer decide how
/// they are used.
///
/// ```dart
/// AsciiFrameGlyphs(
///   topLeft: '+',
///   topRight: '+',
///   bottomLeft: '+',
///   bottomRight: '+',
///   horizontal: '-',
///   vertical: '|',
/// )
/// ```
final class AsciiFrameGlyphs {
  /// Creates frame glyphs after validating every token.
  ///
  /// Throws [ArgumentError] immediately when a token is empty, contains a
  /// Unicode or control character, or is longer than one terminal cell.
  AsciiFrameGlyphs({
    required String topLeft,
    required String topRight,
    required String bottomLeft,
    required String bottomRight,
    required String horizontal,
    required String vertical,
  }) : topLeft = validateAsciiGlyphToken(
         topLeft,
         role: 'topLeft',
         singleCell: true,
       ),
       topRight = validateAsciiGlyphToken(
         topRight,
         role: 'topRight',
         singleCell: true,
       ),
       bottomLeft = validateAsciiGlyphToken(
         bottomLeft,
         role: 'bottomLeft',
         singleCell: true,
       ),
       bottomRight = validateAsciiGlyphToken(
         bottomRight,
         role: 'bottomRight',
         singleCell: true,
       ),
       horizontal = validateAsciiGlyphToken(
         horizontal,
         role: 'horizontal',
         singleCell: true,
       ),
       vertical = validateAsciiGlyphToken(
         vertical,
         role: 'vertical',
         singleCell: true,
       );

  /// Glyph placed at the top-left corner.
  final String topLeft;

  /// Glyph placed at the top-right corner.
  final String topRight;

  /// Glyph placed at the bottom-left corner.
  final String bottomLeft;

  /// Glyph placed at the bottom-right corner.
  final String bottomRight;

  /// Repeated glyph used for horizontal edges.
  final String horizontal;

  /// Repeated glyph used for vertical edges.
  final String vertical;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AsciiFrameGlyphs &&
            other.topLeft == topLeft &&
            other.topRight == topRight &&
            other.bottomLeft == bottomLeft &&
            other.bottomRight == bottomRight &&
            other.horizontal == horizontal &&
            other.vertical == vertical;
  }

  @override
  int get hashCode => Object.hash(
    topLeft,
    topRight,
    bottomLeft,
    bottomRight,
    horizontal,
    vertical,
  );

  @override
  String toString() {
    return 'AsciiFrameGlyphs(topLeft: $topLeft, topRight: $topRight, '
        'bottomLeft: $bottomLeft, bottomRight: $bottomRight, '
        'horizontal: $horizontal, vertical: $vertical)';
  }
}
