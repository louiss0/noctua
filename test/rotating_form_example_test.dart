import 'package:nocterm/nocterm.dart';
import 'package:test/test.dart';
import 'package:noctua/noctua.dart';

import '../example/rotating_form_example.dart';

void main() {
  group('rotating form example color axis', () {
    test('offers the six built-in Nocterm color themes', () {
      expect(rotatingColorThemes.map((entry) => entry.name), [
        'dark',
        'light',
        'nord',
        'dracula',
        'catppuccinMocha',
        'gruvboxDark',
      ]);
      expect(rotatingColorThemes.map((entry) => entry.data), [
        TuiThemeData.dark,
        TuiThemeData.light,
        TuiThemeData.nord,
        TuiThemeData.dracula,
        TuiThemeData.catppuccinMocha,
        TuiThemeData.gruvboxDark,
      ]);
    });

    test('resolves color theme names and rejects unknown names', () {
      expect(rotatingColorThemeForName('nord'), same(TuiThemeData.nord));
      expect(
        rotatingColorThemeForName('catppuccinMocha'),
        same(TuiThemeData.catppuccinMocha),
      );
      expect(rotatingColorThemeForName('neon'), isNull);
    });

    test('uses an explicit theme instead of querying terminal colors', () {
      final app = buildRotatingFormExample();

      expect(app.theme, TuiThemeData.dark);
    });

    test('threads the structural theme, width, and ambient theme', () {
      final app = buildRotatingFormExample(
        structureTheme: RotatingFormStructureTheme.modalFrame,
        width: RotatingFormWidth.compact,
        colorTheme: TuiThemeData.nord,
      );

      expect(app.theme, TuiThemeData.nord);
      final workflow =
          app.child!
              as SubmissionWorkflow<
                RotatingFormSubmission,
                RotatingFormSubmission,
                RotatingFormSubmission
              >;
      final form =
          workflow.builder((_) {}, FormController(), false) as RotatingForm;
      expect(form.structureTheme, RotatingFormStructureTheme.modalFrame);
      expect(form.width, RotatingFormWidth.compact);
    });
  });
}
