import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

import 'test_fields.dart';

final _signatureChrome = 'SIGNATURE: ${'_' * 22}';

void expectStrictAsciiTerminal(
  NoctermTester tester, {
  List<String> preservedUserText = const [],
}) {
  var output = tester.terminalState.getText();
  for (final userText in preservedUserText) {
    output = output.replaceAll(userText, '');
  }
  for (final rune in output.runes) {
    expect(
      rune == 0x0a || (rune >= 0x20 && rune <= 0x7e),
      isTrue,
      reason:
          'Noctua-owned review chrome emitted non-printable-ASCII rune '
          'U+${rune.toRadixString(16).padLeft(4, '0')}',
    );
  }
}

void main() {
  test(
    'Review Spine renders strict-ASCII attrs rows, masks, and signature chrome',
    () async {
      await testNocterm(
        'ascii review spine document',
        size: const Size(72, 24),
        (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.reviewSpine,
              child: FormReview.fixed(
                presentation: FormReviewPresentation.attrs,
                sensitiveLabels: const {'passphrase'},
                values: const {
                  'name': 'Ada Lovelace',
                  'email': 'ada@example.com',
                  'passphrase': 'secret',
                  'missing': null,
                  'empty text': '',
                  'empty list': <String>[],
                },
              ),
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('Review'));
          expect(RegExp(r'name\s+= "Ada Lovelace"').hasMatch(output), isTrue);
          expect(
            RegExp(r'email\s+= ada@example\.com').hasMatch(output),
            isTrue,
          );
          expect(RegExp(r'passphrase\s+= \*{8}').hasMatch(output), isTrue);
          expect(RegExp(r'missing\s+= null').hasMatch(output), isTrue);
          expect(output, contains('"empty text" = ""'));
          expect(output, contains('"empty list" = []'));
          expect(output, contains(_signatureChrome));
          expect(RegExp(r'\+-+\+').hasMatch(output), isTrue);
          expectStrictAsciiTerminal(tester);
        },
      );
    },
  );

  test(
    'Review Spine preserves user-supplied Unicode labels and values',
    () async {
      await testNocterm(
        'ascii review unicode user text',
        size: const Size(72, 20),
        (tester) async {
          const unicodeLabel = 'naïve 雪';
          const unicodeValue = 'café 雪';
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.reviewSpine,
              child: FormReview.fixed(
                presentation: FormReviewPresentation.attrs,
                values: const {unicodeLabel: unicodeValue},
              ),
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains(unicodeLabel));
          expect(output, contains(unicodeValue));
          expect(output, contains(_signatureChrome));
          expectStrictAsciiTerminal(
            tester,
            preservedUserText: const [unicodeLabel, unicodeValue],
          );
        },
      );
    },
  );

  test('Review Spine consumes the composed ordinary skin for frames and sensitive masks', () async {
    await testNocterm('hash wall review spine', size: const Size(72, 18), (
      tester,
    ) async {
      await tester.pumpComponent(
        AsciiThemeScope(
          profile: AsciiThemeProfile(
            skin: AsciiSkins.hashWall,
            shellTreatment: AsciiShellTreatment.reviewSpine,
          ),
          child: FormReview.fixed(
            presentation: FormReviewPresentation.attrs,
            sensitiveLabels: const {'secret'},
            values: const {'secret': 'token'},
          ),
        ),
      );

      final output = tester.terminalState.getText();
      expect(RegExp(r'secret\s+= #{8}').hasMatch(output), isTrue);
      expect(RegExp(r'#=+#').hasMatch(output), isTrue);
      expect(output, contains(_signatureChrome));
      expectStrictAsciiTerminal(tester);
    });
  });

  test('an explicitly supplied Unicode sensitive mask remains authoritative in ASCII mode', () async {
    await testNocterm('ascii review custom mask', (tester) async {
      await tester.pumpComponent(
        AsciiThemeScope(
          profile: AsciiThemePresets.reviewSpine,
          child: FormReview.fixed(
            presentation: FormReviewPresentation.attrs,
            maskedValue: '••••••••',
            sensitiveLabels: const {'secret'},
            values: const {'secret': 'token'},
          ),
        ),
      );

      expect(tester.terminalState.containsText('secret = ••••••••'), isTrue);
    });
  });

  test('Review Spine uses neutral fallback for JSON presentation', () async {
    await testNocterm('ascii review spine json fallback', (tester) async {
      await tester.pumpComponent(
        AsciiThemeScope(
          profile: AsciiThemePresets.reviewSpine,
          child: FormReview.fixed(
            sensitiveLabels: const {'secret'},
            values: const {'name': 'Ada', 'secret': 'token'},
          ),
        ),
      );

      final output = tester.terminalState.getText();
      expect(output, contains('"name": "Ada"'));
      expect(output, contains('"secret": "********"'));
      expect(output, isNot(contains('name | Ada')));
      expect(output, isNot(contains('SIGNATURE:')));
      expectStrictAsciiTerminal(tester);
    });
  });

  test(
    'unsupported shell treatments fall back to neutral ASCII review chrome',
    () async {
      await testNocterm('ascii neutral review fallback', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.stepRail,
            child: FormReview.fixed(
              presentation: FormReviewPresentation.attrs,
              sensitiveLabels: const {'secret'},
              values: const {'name': 'Ada', 'secret': 'token'},
            ),
          ),
        );

        final output = tester.terminalState.getText();
        expect(RegExp(r'name\s+= Ada').hasMatch(output), isTrue);
        expect(RegExp(r'secret\s+= \*{8}').hasMatch(output), isTrue);
        expect(output, isNot(contains('secret | ********')));
        expect(output, isNot(contains('SIGNATURE:')));
        expectStrictAsciiTerminal(tester);
      });
    },
  );

  test('Review Spine live review keeps answer values and updates as field state changes', () async {
    await testNocterm('ascii live review formatting', (tester) async {
      await tester.pumpComponent(
        AsciiThemeScope(
          profile: AsciiThemePresets.reviewSpine,
          child: SingleForm(
            review: const FormReview(
              presentation: FormReviewPresentation.attrs,
            ),
            onSuccess: (_) => null,
            children: [const TestCounterField(label: 'age', initialValue: 18)],
          ),
        ),
      );

      var output = tester.terminalState.getText();
      expect(RegExp(r'age\s+= 18').hasMatch(output), isTrue);

      await tester.sendArrowUp();
      output = tester.terminalState.getText();
      expect(RegExp(r'age\s+= 19').hasMatch(output), isTrue);
      expect(output, isNot(contains('age | 19')));
    });
  });

  test('Review Spine editable jumpback, signature, submit placement, focus order, and submission map stay intact', () async {
    await testNocterm(
      'ascii review spine interaction',
      size: const Size(48, 30),
      (tester) async {
        final controller = FormController();
        final submissions = <Map<String, Object?>>[];
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemeProfile(
              skin: AsciiSkins.caretGate,
              shellTreatment: AsciiShellTreatment.reviewSpine,
            ),
            child: PaginatedForm(
              review: const PaginatedFormReview(
                presentation: PaginatedFormReviewPresentation.editable,
                submitLabel: 'Finish',
              ),
              controller: controller,
              onSuccess: (values) {
                submissions.add(values);
                return null;
              },
              fieldSets: const [
                FieldSet(
                  name: 'Identity',
                  children: [TestTextField(label: 'name')],
                ),
              ],
            ),
          ),
        );

        await tester.enterText('Ada');
        await tester.sendTab();
        await tester.sendEnter();
        expect(controller.activeFieldSetIndex, 1);

        var output = tester.terminalState.getText();
        expect(output, contains('Identity'));
        expect(RegExp(r'name\s+= Ada').hasMatch(output), isTrue);
        expect(output, contains('< Edit >'));
        expect(output, contains('< Finish >'));
        expect(RegExp(r'SIGNATURE: _+\s*< Finish >').hasMatch(output), isTrue);

        // The first focus stop is the attrs row; Tab reaches the Edit action.
        await tester.sendTab();
        await tester.sendEnter();
        expect(controller.activeFieldSetIndex, 0);
        expect(tester.terminalState.containsText('Step 1/2: Identity'), isTrue);

        // Return to Review. Tab moves row -> Edit -> Finish; the decorative
        // signature line must not be a field or focus stop.
        await tester.sendTab();
        await tester.sendEnter();
        expect(controller.activeFieldSetIndex, 1);
        await tester.sendTab();
        await tester.sendTab();
        await tester.sendEnter();

        expect(submissions, [
          {'name': 'Ada'},
        ]);
        expect(submissions.single.containsKey('signature'), isFalse);
        expect(submissions.single.containsKey('SIGNATURE'), isFalse);
      },
    );
  });

  test(
    'no ASCII scope preserves compatibility review output exactly',
    () async {
      await testNocterm('compatibility review output', (tester) async {
        await tester.pumpComponent(
          FormReview.fixed(
            sensitiveLabels: const {'secret'},
            values: const {'secret': 'token'},
          ),
        );

        final output = tester.terminalState.getText();
        expect(output, contains('"secret": "••••••••"'));
        expect(output, isNot(contains('secret | ********')));
        expect(output, isNot(contains('SIGNATURE:')));
      });
    },
  );
}
