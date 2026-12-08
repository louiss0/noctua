import 'package:nocterm/nocterm.dart';

/// The persistent affordance for the fixed generated-help key.
class FormHelpHint extends StatelessComponent {
  const FormHelpHint({super.key, this.onAccentBand = false});

  /// Whether the hint sits on a primary-filled accent band.
  final bool onAccentBand;

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    return Text(
      'F1 help',
      style: TextStyle(
        color: onAccentBand ? theme.onPrimary : theme.outline,
        backgroundColor: onAccentBand ? theme.primary : null,
      ),
      maxLines: 1,
    );
  }
}
