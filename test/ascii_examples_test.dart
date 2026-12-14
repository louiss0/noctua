import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

import '../example/ascii_component_treatments_example.dart';
import '../example/ascii_form_example.dart';
import '../example/ascii_workflow_example.dart';

void expectAsciiOutput(String output) {
  for (final rune in output.runes) {
    expect(
      rune,
      lessThanOrEqualTo(0x7f),
      reason: 'example emitted non-ASCII chrome or text',
    );
  }
}

String frame(String left, String fill, String right, {required int width}) {
  return '$left${fill * (width - 2)}$right';
}

Future<void> advanceOneWorkflowPage(NoctermTester tester) async {
  await tester.sendKeyEvent(
    const KeyboardEvent(
      logicalKey: LogicalKey.keyX,
      modifiers: ModifierKeys(ctrl: true),
    ),
  );
  await tester.sendKeyEvent(
    const KeyboardEvent(logicalKey: LogicalKey.arrowRight),
  );
  await tester.sendKeyEvent(const KeyboardEvent(logicalKey: LogicalKey.escape));
}

void main() {
  group('ASCII foundational form example', () {
    test('threads explicit ambient and ASCII skin choices into the app', () {
      final app = buildAsciiFormExample(
        skin: AsciiSkins.bracketEngine,
        colorTheme: TuiThemeData.nord,
      );

      expect(app.theme, TuiThemeData.nord);
      expect(app.child, isA<AsciiThemeScope>());
      final scope = app.child! as AsciiThemeScope;
      expect(scope.profile.skin, AsciiSkins.bracketEngine);
    });

    test('resolves foundational skin and ambient theme CLI names', () {
      expect(asciiFormSkinForName('classicPlus'), AsciiSkins.classicPlus);
      expect(
        asciiFormSkinForName('underscoreTypeform'),
        AsciiSkins.underscoreTypeform,
      );
      expect(asciiFormSkinForName('not-a-skin'), isNull);
      expect(asciiFormColorThemeForName('dracula'), TuiThemeData.dracula);
      expect(asciiFormColorThemeForName('not-a-theme'), isNull);
    });

    test(
      'renders the universal skin with a visible nested scope override',
      () async {
        await testNocterm(
          'ascii form example nested skin',
          size: const Size(100, 40),
          (tester) async {
            await tester.pumpComponent(buildAsciiFormExample().child!);

            final output = tester.terminalState.getText();
            expect(output, contains('Universal ASCII skin'));
            expect(output, contains(frame('+', '=', '+', width: 28)));
            expect(output, contains(frame('<', '-', '>', width: 28)));
            expect(output, contains('[ Save profile ]'));
            expect(output, contains('Nested override'));
            expectAsciiOutput(output);
          },
        );
      },
    );

    test('remains interactive and submits through SubmissionSession', () async {
      await testNocterm(
        'ascii form example submission',
        size: const Size(100, 36),
        (tester) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            buildAsciiFormExample(
              onSuccess: (values) {
                submitted = values;
                return null;
              },
            ).child!,
          );

          await tester.enterText('Ada');
          for (var index = 0; index < 4; index++) {
            await tester.sendTab();
          }
          await tester.sendEnter();

          expect(submitted, isNotNull);
          expect(submitted!['operator name'], 'Ada');
          expect(submitted!['contact channel'], 'email');
          expect(submitted!['status beacon'], true);
          expect(submitted!['nested note'], 'local override');
          expect(
            tester.terminalState.containsText('ASCII form submitted'),
            isTrue,
          );
        },
      );
    });
  });

  group('ASCII component treatments example', () {
    test('threads explicit ambient and ordinary skin choices into the app', () {
      final app = buildAsciiComponentTreatmentsExample(
        skin: AsciiSkins.starConsole,
        colorTheme: TuiThemeData.light,
      );

      expect(app.theme, TuiThemeData.light);
      final scope = app.child! as AsciiThemeScope;
      expect(scope.profile.skin, AsciiSkins.starConsole);
      expect(
        scope.profile.componentTreatments,
        contains(AsciiComponentTreatment.gaugeCluster),
      );
    });

    test('resolves ordinary skin and ambient theme CLI names', () {
      expect(asciiComponentSkinForName('gaugeCluster'), isNull);
      expect(asciiComponentSkinForName('softSlash'), AsciiSkins.softSlash);
      expect(
        asciiComponentColorThemeForName('gruvboxDark'),
        TuiThemeData.gruvboxDark,
      );
      expect(asciiComponentColorThemeForName('unknown'), isNull);
    });

    test(
      'shows Gauge Cluster, nested override, and neutral fallback together',
      () async {
        await testNocterm(
          'ascii component example treatments',
          size: const Size(110, 38),
          (tester) async {
            await tester.pumpComponent(
              buildAsciiComponentTreatmentsExample().child!,
            );

            final output = tester.terminalState.getText();
            expect(output, contains('[-] [=====|-|--] 50 [+]'));
            expect(output, contains('[=====o-|--] 60'));
            expect(output, contains('[*******o--] 80'));
            expect(output, contains(frame('+', '-', '+', width: 30)));
            expect(output, contains('Neutral fallback'));
            expect(output, contains('Nested override'));
            expectAsciiOutput(output);
          },
        );
      },
    );

    test(
      'numeric interaction remains unchanged and submission stays in the TUI',
      () async {
        await testNocterm(
          'ascii component example interaction',
          size: const Size(110, 40),
          (tester) async {
            Map<String, Object?>? submitted;
            await tester.pumpComponent(
              buildAsciiComponentTreatmentsExample(
                onSuccess: (values) {
                  submitted = values;
                  return null;
                },
              ).child!,
            );

            await tester.sendArrowUp();
            for (var index = 0; index < 4; index++) {
              await tester.sendTab();
            }
            await tester.sendEnter();

            expect(submitted, isNotNull);
            expect(submitted!['volume'], 51);
            expect(submitted!['tolerance'], 60);
            expect(submitted!['operator note'], 'plain text control');
            expect(submitted!['nested gain'], 80);
            expect(
              tester.terminalState.containsText(
                'ASCII component values submitted',
              ),
              isTrue,
            );
          },
        );
      },
    );
  });

  group('ASCII workflow shell example', () {
    test(
      'threads explicit ambient and shell treatment choices into the app',
      () {
        final app = buildAsciiWorkflowExample(
          shellTreatment: AsciiShellTreatment.breadcrumbWizard,
          colorTheme: TuiThemeData.catppuccinMocha,
        );

        expect(app.theme, TuiThemeData.catppuccinMocha);
        final scope = app.child! as AsciiThemeScope;
        expect(
          scope.profile.shellTreatment,
          AsciiShellTreatment.breadcrumbWizard,
        );
      },
    );

    test('resolves shell treatment and ambient theme CLI names', () {
      expect(
        asciiWorkflowShellTreatmentForName('stepRail'),
        AsciiShellTreatment.stepRail,
      );
      expect(
        asciiWorkflowShellTreatmentForName('milestoneLine'),
        AsciiShellTreatment.milestoneLine,
      );
      expect(asciiWorkflowShellTreatmentForName('pipelineRunner'), isNull);
      expect(asciiWorkflowColorThemeForName('nord'), TuiThemeData.nord);
      expect(asciiWorkflowColorThemeForName('unknown'), isNull);
    });

    test('renders Step Rail and updates it while navigating', () async {
      await testNocterm(
        'ascii workflow example step rail',
        size: const Size(110, 38),
        (tester) async {
          await tester.pumpComponent(buildAsciiWorkflowExample().child!);

          expect(tester.terminalState.containsText('[>] 1 Profile'), isTrue);
          expect(tester.terminalState.containsText('[ ] 2 Contact'), isTrue);
          expect(tester.terminalState.containsText('[ ] 3 Review'), isTrue);
          expect(
            tester.terminalState.containsText('Neutral field chrome'),
            isTrue,
          );

          await advanceOneWorkflowPage(tester);
          expect(tester.terminalState.containsText('[x] 1 Profile'), isTrue);
          expect(tester.terminalState.containsText('[>] 2 Contact'), isTrue);

          await advanceOneWorkflowPage(tester);
          expect(tester.terminalState.containsText('[x] 2 Contact'), isTrue);
          expect(tester.terminalState.containsText('[>] 3 Review'), isTrue);
          expectAsciiOutput(tester.terminalState.getText());
        },
      );
    });

    test('submits the paginated workflow through SubmissionSession', () async {
      await testNocterm(
        'ascii workflow example submission',
        size: const Size(110, 40),
        (tester) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            buildAsciiWorkflowExample(
              onSuccess: (values) {
                submitted = values;
                return null;
              },
            ).child!,
          );

          await advanceOneWorkflowPage(tester);
          await advanceOneWorkflowPage(tester);
          await tester.sendTab();
          await tester.sendTab();
          await tester.sendEnter();

          expect(submitted, isNotNull);
          expect(
            submitted!.keys,
            containsAll(['operator name', 'email', 'handoff notes']),
          );
          expect(
            tester.terminalState.containsText('ASCII workflow submitted'),
            isTrue,
          );
        },
      );
    });
  });
}
