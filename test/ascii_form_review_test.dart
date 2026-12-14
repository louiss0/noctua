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
  test('Review Spine renders strict-ASCII ledger rows, grouping, masks, empty punctuation, and signature chrome', () async {
    await testNocterm('ascii review spine document', size: const Size(72, 24), (
      tester,
    ) async {
      await tester.pumpComponent(
        AsciiThemeScope(
          profile: AsciiThemePresets.reviewSpine,
          child: FormReview.fixed(
            sensitiveLabels: const {'passphrase'},
            groupRows: (rows) => {
              'Identity': rows
                  .where(
                    (row) =>
                        row.label == 'name' ||
                        row.label == 'email' ||
                        row.label == 'missing',
                  )
                  .toList(),
              'Secrets and blanks': rows
                  .where(
                    (row) =>
                        row.label == 'passphrase' ||
                        row.label == 'empty text' ||
                        row.label == 'empty list',
                  )
                  .toList(),
            },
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
      expect(output, contains('Identity'));
      expect(output, contains('Secrets and blanks'));
      expect(RegExp(r'name\s+\| Ada Lovelace').hasMatch(output), isTrue);
      expect(RegExp(r'email\s+\| ada@example\.com').hasMatch(output), isTrue);
      expect(output, contains('passphrase | ********'));
      expect(RegExp(r'missing\s+\| \(empty\)').hasMatch(output), isTrue);
      expect(
        RegExp(r'empty text\s+\| \(empty string\)').hasMatch(output),
        isTrue,
      );
      expect(
        RegExp(r'empty list\s+\| \(empty collection\)').hasMatch(output),
        isTrue,
      );
      expect(output, contains(_signatureChrome));
      expect(RegExp(r'\+-+\+').hasMatch(output), isTrue);
      expectStrictAsciiTerminal(tester);
    });
  });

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
            sensitiveLabels: const {'secret'},
            values: const {'secret': 'token'},
          ),
        ),
      );

      final output = tester.terminalState.getText();
      expect(output, contains('secret | ########'));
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
            maskedValue: '••••••••',
            sensitiveLabels: const {'secret'},
            values: const {'secret': 'token'},
          ),
        ),
      );

      expect(tester.terminalState.containsText('secret | ••••••••'), isTrue);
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
              sensitiveLabels: const {'secret'},
              values: const {'name': 'Ada', 'secret': 'token'},
            ),
          ),
        );

        final output = tester.terminalState.getText();
        expect(output, contains('name: Ada'));
        expect(output, contains('secret: ********'));
        expect(output.contains('secret | ********'), isFalse);
        expect(output.contains('SIGNATURE:'), isFalse);
        expectStrictAsciiTerminal(tester);
      });
    },
  );

  test(
    'host row and group builders replace Review Spine presentation',
    () async {
      await testNocterm('ascii review host builders', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.reviewSpine,
            child: Column(
              children: [
                FormReview.fixed(
                  rowBuilder: (context, row) => Text('custom row ${row.label}'),
                  values: const {'name': 'Ada'},
                ),
                FormReview.fixed(
                  groupRows: (rows) => {'custom group': rows},
                  groupBuilder: (context, group, rows) => Column(
                    children: [
                      Text('host group $group'),
                      for (final row in rows) Text('host row ${row.label}'),
                    ],
                  ),
                  values: const {'email': 'ada@example.com'},
                ),
              ],
            ),
          ),
        );

        final output = tester.terminalState.getText();
        expect(output, contains('custom row name'));
        expect(output, contains('host group custom group'));
        expect(output, contains('host row email'));
        expect(output.contains('name | Ada'), isFalse);
        expect(output.contains('SIGNATURE:'), isFalse);
      });
    },
  );

  test('Review Spine live review keeps answer formatting and updates as field state changes', () async {
    await testNocterm('ascii live review formatting', (tester) async {
      await tester.pumpComponent(
        AsciiThemeScope(
          profile: AsciiThemePresets.reviewSpine,
          child: SingleForm(
            onSuccess: (_) => null,
            children: [
              const TestCounterField(label: 'age', initialValue: 18),
              FormReview(
                valueFormatter: (field, value) =>
                    field.label == 'age' ? '$value years' : null,
              ),
            ],
          ),
        ),
      );

      var output = tester.terminalState.getText();
      expect(RegExp(r'age\s+\| 18 years').hasMatch(output), isTrue);

      await tester.sendArrowUp();
      output = tester.terminalState.getText();
      expect(RegExp(r'age\s+\| 19 years').hasMatch(output), isTrue);
      expect(output.contains('age: 19 years'), isFalse);
    });
  });

  test('Review Spine Edit jumpback, decorative signature, submit placement, focus order, and submission map stay intact', () async {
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
                FieldSet(
                  name: 'Review',
                  ownsSubmitAction: true,
                  children: [
                    FormReview(fieldSetEditing: true, submitLabel: 'Finish'),
                  ],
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
        expect(RegExp(r'name\s+\| Ada').hasMatch(output), isTrue);
        expect(output, contains('< Edit >'));
        expect(output, contains('< Finish >'));
        expect(RegExp(r'SIGNATURE: _+\s*< Finish >').hasMatch(output), isTrue);

        // The first review action is still the field-set Edit jumpback.
        await tester.sendEnter();
        expect(controller.activeFieldSetIndex, 0);
        expect(tester.terminalState.containsText('Step 1/2: Identity'), isTrue);

        // Return to Review. One Tab moves past Edit directly to Finish:
        // the decorative signature line must not be a field or focus stop.
        await tester.sendTab();
        await tester.sendEnter();
        expect(controller.activeFieldSetIndex, 1);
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
        expect(output, contains('secret: ••••••••'));
        expect(output.contains('secret | ********'), isFalse);
        expect(output.contains('SIGNATURE:'), isFalse);
      });
    },
  );
}
