/// Validates one ASCII glyph token for a public ASCII theme value type.
///
/// Printable ASCII means U+0020 through U+007E, inclusive. Space is printable
/// and is therefore a valid glyph cell for arrangements that intentionally
/// leave a surface blank.
String validateAsciiGlyphToken(
  String value, {
  required String role,
  bool singleCell = false,
}) {
  if (value.isEmpty) {
    throw ArgumentError.value(
      value,
      role,
      '$role must be a non-empty printable ASCII glyph token',
    );
  }

  for (final rune in value.runes) {
    if (rune < 0x20 || rune > 0x7e) {
      final hex = rune.toRadixString(16).toUpperCase().padLeft(4, '0');
      throw ArgumentError.value(
        value,
        role,
        '$role must contain only printable ASCII characters '
        '(U+0020 through U+007E); found U+$hex',
      );
    }
  }

  if (singleCell && value.length != 1) {
    throw ArgumentError.value(
      value,
      role,
      '$role must be exactly one printable ASCII terminal cell',
    );
  }

  return value;
}
