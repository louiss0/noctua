/// Arrangement of the ASCII border chrome around an individual control.
///
/// This is presentation chrome only. It does not alter field ownership,
/// focus order, key handling, answer type, validation, or submission order.
enum AsciiControlBorderArrangement {
  /// A complete rectangular frame with corners and all four edges.
  fullBox,

  /// Only the left vertical rail is shown.
  leftRail,

  /// Only the right vertical rail is shown.
  rightRail,

  /// Both vertical rails are shown without top or bottom horizontal edges.
  pairedSideRails,

  /// Only an underline is shown beneath the control.
  underlineOnly,
}
