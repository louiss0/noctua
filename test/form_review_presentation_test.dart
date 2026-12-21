import 'package:nocterm/nocterm.dart' hide isNotEmpty;
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

import 'test_fields.dart';

String normalizedOutput(NoctermTester tester) {
  return tester.terminalState
      .getText()
      .split('\n')
      .map((line) => line.replaceFirst(RegExp(r' +$'), ''))
      .join('\n');
}

Future<List<Object>> mountErrors(Component component) async {
  final reported = <Object>[];
  final previous = NoctermError.onError;
  NoctermError.onError = (details) => reported.add(details.exception);
  try {
    await testNocterm('review configuration error', (tester) async {
      try {
        await tester.pumpComponent(component);
      } catch (error) {
        reported.add(error);
      }
    });
  } finally {
    NoctermError.onError = previous;
  }
  return reported;
}

void main() {
  group('JSON review presentation', () {
    test(
      'fixed JSON preserves exact empty, false, zero, and nested values',
      () async {
        await testNocterm('fixed json review', size: const Size(80, 40), (
          tester,
        ) async {
          await tester.pumpComponent(
            FormReview.fixed(
              heading: 'Payload',
              values: {
                'missing': null,
                'empty text': '',
                'flag': false,
                'count': 0,
                'empty list': const <String>[],
                'empty map': const <String, Object?>{},
                'tags': const ['alpha', 'beta'],
                'nested': const {
                  'inner': [1, 2],
                },
                'path': const FilePathValue('build/out.txt'),
                'color': const RgbColor(102, 51, 153),
                'date': Date(2026, 3, 4),
                'time': Time(5, 6, 7),
                'timestamp': DateTime.utc(2026, 3, 4, 5, 6, 7),
                'object': const _ReviewObject(),
              },
            ),
          );

          final output = normalizedOutput(tester);
          expect(output, contains('Payload'));
          expect(output, contains('{\n  "missing": null,'));
          expect(output, contains('"empty text": "",'));
          expect(output, contains('"flag": false,'));
          expect(output, contains('"count": 0,'));
          expect(output, contains('"empty list": [],'));
          expect(output, contains('"empty map": {},'));
          expect(output, contains('"tags": [\n    "alpha",\n    "beta"\n  ],'));
          expect(
            output,
            contains(
              '"nested": {\n    "inner": [\n      1,\n      2\n    ]\n  },',
            ),
          );
          expect(output, contains('"path": "build/out.txt",'));
          expect(output, contains('"color": "#663399",'));
          expect(output, contains('"date": "2026-03-04",'));
          expect(output, contains('"time": "05:06:07",'));
          expect(output, contains('"timestamp": "2026-03-04T05:06:07.000Z",'));
          expect(output, contains('"object": "review-object"\n}'));
        });
      },
    );

    test(
      'live JSON updates as answers change and keeps exact submission',
      () async {
        await testNocterm('live json review', size: const Size(80, 30), (
          tester,
        ) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            SingleForm(
              review: const FormReview(),
              onSuccess: (values) {
                submitted = values;
                return null;
              },
              children: const [
                TestTextField(label: 'name'),
                TestCounterField(label: 'age', initialValue: 18),
              ],
            ),
          );

          expect(tester.terminalState.containsText('"name": ""'), isTrue);
          expect(tester.terminalState.containsText('"age": 18'), isTrue);

          await tester.enterText('Ada');
          expect(tester.terminalState.containsText('"name": "Ada"'), isTrue);

          await tester.sendTab();
          await tester.sendArrowUp();
          expect(tester.terminalState.containsText('"age": 19'), isTrue);

          await tester.sendTab();
          await tester.sendEnter();
          expect(submitted, {'name': 'Ada', 'age': 19});
        });
      },
    );

    test(
      'sensitive answers stay masked in JSON while submission stays real',
      () async {
        await testNocterm('sensitive json review', size: const Size(80, 30), (
          tester,
        ) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            SingleForm(
              review: const FormReview(),
              onSuccess: (values) {
                submitted = values;
                return null;
              },
              children: const [PasswordInput(label: 'password')],
            ),
          );

          await tester.enterText('secret');
          expect(
            tester.terminalState.containsText('"password": "••••••••"'),
            isTrue,
          );
          expect(tester.terminalState.containsText('secret'), isFalse);

          await tester.sendTab();
          await tester.sendEnter();
          expect(submitted?['password'], 'secret');
        });
      },
    );

    test(
      'sensitive empty values stay exact while sensitive false and zero mask',
      () async {
        await testNocterm(
          'sensitive empty json review',
          size: const Size(80, 24),
          (tester) async {
            await tester.pumpComponent(
              FormReview.fixed(
                sensitiveLabels: const {
                  'empty secret',
                  'empty list',
                  'secret',
                  'false secret',
                  'zero secret',
                },
                values: const {
                  'empty secret': '',
                  'empty list': <String>[],
                  'secret': ['token'],
                  'false secret': false,
                  'zero secret': 0,
                },
              ),
            );

            final output = tester.terminalState.getText();
            expect(output, contains('"empty secret": ""'));
            expect(output, contains('"empty list": []'));
            expect(output, contains('"secret": "••••••••"'));
            expect(output, contains('"false secret": "••••••••"'));
            expect(output, contains('"zero secret": "••••••••"'));
          },
        );
      },
    );

    test('unrepresentable values fail loudly', () async {
      final circular = <Object?>[];
      circular.add(circular);

      for (final values in <Map<String, Object?>>[
        {'bad': double.nan},
        {'bad': double.infinity},
        {'bad': circular},
        {
          'bad': {1: 'non-string key'},
        },
      ]) {
        final errors = await mountErrors(FormReview.fixed(values: values));
        expect(errors, isNotEmpty, reason: 'values: $values');
      }
    });
  });

  group('attrs review presentation', () {
    test('wide attrs aligns keys, quotes, and canonical values', () async {
      await testNocterm('wide attrs review', size: const Size(80, 30), (
        tester,
      ) async {
        await tester.pumpComponent(
          FormReview.fixed(
            heading: 'Answers',
            presentation: FormReviewPresentation.attrs,
            values: {
              'name': 'Ada',
              'empty text': '',
              'flag': false,
              'count': 0,
              'missing': null,
              'tags': const ['alpha', 'beta'],
              'prefs': const {'theme': 'dark', 'lang': 'en'},
              'color': const RgbColor(102, 51, 153),
              'date': Date(2026, 3, 4),
              'path': const FilePathValue('/tmp/a b'),
              'eq=key': 'value=one',
              'quote"key': 'say "hi"',
              'nbsp\u00A0key': 'ctrl\u0001value',
            },
          ),
        );

        final output = normalizedOutput(tester);
        expect(output, contains('Answers'));
        for (final line in [
          r'name\s+= Ada',
          r'"empty text"\s+= ""',
          r'flag\s+= false',
          r'count\s+= 0',
          r'missing\s+= null',
          r'tags\s+= "\[alpha beta\]"',
          r'prefs\s+= "map\[lang:en theme:dark\]"',
          r'color\s+= #663399',
          r'date\s+= 2026-03-04',
          r'path\s+= "/tmp/a b"',
          r'"eq=key"\s+= "value=one"',
          r'"quote\\"key"\s+= "say \\"hi\\""',
          r'"nbsp\\u00a0key"\s+= "ctrl\\x01value"',
        ]) {
          expect(
            RegExp('^$line\$', multiLine: true).hasMatch(output),
            isTrue,
            reason: 'missing attrs line: $line\n$output',
          );
        }
      });
    });

    test('attrs aligns and wraps by terminal cell width', () async {
      await testNocterm('unicode attrs alignment', size: const Size(30, 20), (
        tester,
      ) async {
        await tester.pumpComponent(
          FormReview.fixed(
            heading: null,
            presentation: FormReviewPresentation.attrs,
            values: const {'名前': 'x', 'abcd': 'y'},
          ),
        );

        final output = normalizedOutput(tester);
        expect(output, contains('名前 = x'));
        expect(output, contains('abcd = y'));
      });

      await testNocterm('unicode attrs wrapping', size: const Size(12, 20), (
        tester,
      ) async {
        await tester.pumpComponent(
          FormReview.fixed(
            heading: null,
            presentation: FormReviewPresentation.attrs,
            values: const {'k': '東京タワー'},
          ),
        );

        final output = normalizedOutput(tester);
        expect(output, contains('k = 東京タワ\n    ー'));
      });
    });

    test('attrs quotes a whitespace-containing sensitive mask', () async {
      await testNocterm('quoted attrs mask', size: const Size(40, 20), (
        tester,
      ) async {
        await tester.pumpComponent(
          FormReview.fixed(
            heading: null,
            presentation: FormReviewPresentation.attrs,
            maskedValue: 'secret mask',
            sensitiveLabels: const {'token'},
            values: const {'token': 'value'},
          ),
        );

        expect(normalizedOutput(tester), contains('token = "secret mask"'));
      });
    });

    test(
      'compact fallback applies across the whole review when keys are long',
      () async {
        await testNocterm('compact attrs review', size: const Size(20, 24), (
          tester,
        ) async {
          await tester.pumpComponent(
            FormReview.fixed(
              heading: null,
              presentation: FormReviewPresentation.attrs,
              values: const {
                'verylongkey': 'value',
                'k': 'abcdefghijklmnopqrstuvwxyz',
              },
            ),
          );

          final output = normalizedOutput(tester);
          expect(output, isNot(contains('verylongkey = value')));
          expect(output, contains('verylongkey=value'));
          expect(output, contains('k=abcdefghijklmnopqr\n  stuvwxyz'));
        });
      },
    );

    test(
      'compact fallback also applies when wide syntax leaves no value cell',
      () async {
        await testNocterm('tiny attrs review', size: const Size(4, 10), (
          tester,
        ) async {
          await tester.pumpComponent(
            FormReview.fixed(
              heading: null,
              presentation: FormReviewPresentation.attrs,
              values: const {'k': 'v'},
            ),
          );

          expect(normalizedOutput(tester), contains('k=v'));
        });
      },
    );

    test(
      'wide attrs continuation lines align under the shared value column',
      () async {
        await testNocterm(
          'wide wrapping attrs review',
          size: const Size(20, 24),
          (tester) async {
            await tester.pumpComponent(
              FormReview.fixed(
                heading: null,
                presentation: FormReviewPresentation.attrs,
                values: const {'k': 'abcdefghijklmnopqrstuvwxyz'},
              ),
            );

            final output = normalizedOutput(tester);
            expect(output, contains('k = abcdefghijklmnop\n    qrstuvwxyz'));
          },
        );
      },
    );

    test('long attrs keys wrap rather than erase the value', () async {
      await testNocterm('long key attrs review', size: const Size(12, 20), (
        tester,
      ) async {
        await tester.pumpComponent(
          FormReview.fixed(
            heading: null,
            presentation: FormReviewPresentation.attrs,
            values: const {'abcdefghijkl': 'value'},
          ),
        );

        final output = tester.terminalState.getText();
        expect(output, contains('abcdefghij'));
        expect(output, contains('kl=value'));
      });
    });

    test('static attrs adds no focus stops or activation behavior', () async {
      await testNocterm('static attrs traversal', size: const Size(80, 24), (
        tester,
      ) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            review: const FormReview(
              presentation: FormReviewPresentation.attrs,
            ),
            onSuccess: (values) {
              submitted = values;
              return null;
            },
            children: const [TestTextField(label: 'name', initialValue: 'Ada')],
          ),
        );

        expect(tester.terminalState.containsText('name = Ada'), isTrue);
        await tester.sendTab();
        await tester.sendEnter();
        expect(submitted, {'name': 'Ada'});
      });
    });

    test(
      'attrs is available for fixed and live reviews consistently',
      () async {
        await testNocterm('live attrs review', size: const Size(80, 24), (
          tester,
        ) async {
          await tester.pumpComponent(
            SingleForm(
              review: const FormReview(
                presentation: FormReviewPresentation.attrs,
              ),
              onSuccess: (_) => null,
              children: const [TestTextField(label: 'name')],
            ),
          );

          expect(tester.terminalState.containsText('name = ""'), isTrue);
          await tester.enterText('Ada');
          expect(tester.terminalState.containsText('name = Ada'), isTrue);
        });
      },
    );
  });

  group('paginated review presentation', () {
    test('paginated review defaults to JSON presentation', () async {
      await testNocterm('paginated default json', size: const Size(80, 30), (
        tester,
      ) async {
        final controller = FormController();
        await tester.pumpComponent(
          PaginatedForm(
            controller: controller,
            review: const PaginatedFormReview(),
            onSuccess: (_) => null,
            fieldSets: const [
              FieldSet(
                name: 'Identity',
                children: [TestTextField(label: 'name')],
              ),
            ],
          ),
        );

        await tester.enterText('Ada');
        controller.setActiveFieldSet(1);
        await tester.pump();
        expect(tester.terminalState.containsText('"name": "Ada"'), isTrue);
      });
    });

    test('paginated JSON and attrs use the paginated review type', () async {
      await testNocterm(
        'paginated review presentations',
        size: const Size(80, 30),
        (tester) async {
          final controller = FormController();
          await tester.pumpComponent(
            PaginatedForm(
              controller: controller,
              review: const PaginatedFormReview(
                presentation: PaginatedFormReviewPresentation.attrs,
              ),
              onSuccess: (_) => null,
              fieldSets: const [
                FieldSet(
                  name: 'Identity',
                  children: [TestTextField(label: 'name')],
                ),
              ],
            ),
          );

          await tester.enterText('Ada');
          controller.setActiveFieldSet(1);
          await tester.pump();
          expect(tester.terminalState.containsText('name = Ada'), isTrue);
        },
      );
    });

    test(
      'editable review groups rows, focuses them, and jumps to source fields',
      () async {
        await testNocterm(
          'editable review navigation',
          size: const Size(80, 30),
          (tester) async {
            final controller = FormController();
            await tester.pumpComponent(
              PaginatedForm(
                controller: controller,
                review: const PaginatedFormReview(
                  presentation: PaginatedFormReviewPresentation.editable,
                  editLabel: 'Change',
                ),
                onSuccess: (_) => null,
                fieldSets: const [
                  FieldSet(
                    name: 'Identity',
                    children: [TestTextField(label: 'name')],
                  ),
                  FieldSet(
                    name: 'Contact',
                    children: [TestTextField(label: 'email')],
                  ),
                ],
              ),
            );

            await tester.enterText('Ada');
            controller.setActiveFieldSet(2);
            await tester.pump();

            final output = normalizedOutput(tester);
            expect(output, contains('Identity'));
            expect(output, contains('Contact'));
            expect(RegExp(r'name\s+= Ada').hasMatch(output), isTrue);
            expect(output, contains('email = ""'));
            expect(output, contains('[ Change ]'));
            final nameY = tester.terminalState.findText('name  = Ada').single.y;
            final identityEditY = tester.terminalState
                .findText('[ Change ]')
                .first
                .y;
            final emailY = tester.terminalState.findText('email = ""').single.y;
            final contactEditY = tester.terminalState
                .findText('[ Change ]')
                .last
                .y;
            expect(identityEditY, greaterThan(nameY));
            expect(emailY, greaterThan(identityEditY));
            expect(contactEditY, greaterThan(emailY));

            // Page and boundary keys add no editing-mode row behavior.
            await tester.sendKey(LogicalKey.pageUp);
            await tester.sendKey(LogicalKey.pageDown);
            await tester.sendKey(LogicalKey.home);
            await tester.sendKey(LogicalKey.end);

            // Initial focus is the first row. Down moves across groups while
            // skipping the Edit action, and wraps at the end.
            await tester.sendArrowDown();
            await tester.sendEnter();
            expect(controller.activeFieldSetIndex, 1);
            expect(
              tester.terminalState.containsText('Step 2/3: Contact'),
              isTrue,
            );

            await tester.enterText('@example.com');
            controller.setActiveFieldSet(2);
            await tester.pump();
            expect(
              tester.terminalState.containsText('email = @example.com'),
              isTrue,
            );

            // Up from the first row wraps to the last row.
            await tester.sendArrowUp();
            await tester.sendEnter();
            expect(controller.activeFieldSetIndex, 1);
            expect(
              tester.terminalState.containsText('Step 2/3: Contact'),
              isTrue,
            );

            // Return to Review; state was retained.
            controller.setActiveFieldSet(2);
            await tester.pump();
            expect(
              RegExp(r'name\s+= Ada').hasMatch(normalizedOutput(tester)),
              isTrue,
            );
            expect(
              tester.terminalState.containsText('email = @example.com'),
              isTrue,
            );
          },
        );
      },
    );

    test('editable rows skip non-row participants for arrow movement but Tab reaches them', () async {
      await testNocterm('editable row traversal', size: const Size(80, 24), (
        tester,
      ) async {
        Map<String, Object?>? submitted;
        final controller = FormController();
        await tester.pumpComponent(
          PaginatedForm(
            controller: controller,
            review: const PaginatedFormReview(
              presentation: PaginatedFormReviewPresentation.editable,
              submitLabel: 'Finish',
            ),
            onSuccess: (values) {
              submitted = values;
              return null;
            },
            fieldSets: const [
              FieldSet(
                name: 'Identity',
                children: [TestTextField(label: 'name')],
              ),
            ],
          ),
        );

        await tester.enterText('Ada');
        controller.setActiveFieldSet(1);
        await tester.pump();

        // Initial focus: the only row. Down wraps back to it rather than
        // moving to the Edit action or Finish.
        await tester.sendArrowDown();
        await tester.sendEnter();
        expect(controller.activeFieldSetIndex, 0);
        expect(tester.terminalState.containsText('Step 1/2: Identity'), isTrue);

        controller.setActiveFieldSet(1);
        await tester.pump();
        // Tab: row -> Edit -> Finish.
        await tester.sendTab();
        await tester.sendTab();
        await tester.sendEnter();
        expect(submitted, {'name': 'Ada'});
      });
    });

    test(
      'focused rows use bold primary treatment and update on movement',
      () async {
        await testNocterm(
          'editable row focus style',
          size: const Size(80, 24),
          (tester) async {
            final controller = FormController();
            await tester.pumpComponent(
              PaginatedForm(
                controller: controller,
                review: const PaginatedFormReview(
                  presentation: PaginatedFormReviewPresentation.editable,
                ),
                onSuccess: (_) => null,
                fieldSets: const [
                  FieldSet(
                    name: 'Identity',
                    children: [
                      TestTextField(label: 'name', initialValue: 'Ada'),
                    ],
                  ),
                  FieldSet(
                    name: 'Contact',
                    children: [TestTextField(label: 'email')],
                  ),
                ],
              ),
            );

            controller.setActiveFieldSet(2);
            await tester.pump();

            bool boldRowContains(String text) {
              return tester.terminalState.getStyledText().any(
                (segment) =>
                    segment.text.contains(text) &&
                    segment.style.fontWeight == FontWeight.bold &&
                    segment.style.color == TuiThemeData.dark.primary,
              );
            }

            expect(boldRowContains('name'), isTrue);
            expect(boldRowContains('email'), isFalse);

            await tester.sendArrowDown();
            expect(boldRowContains('email'), isTrue);
            expect(boldRowContains('name'), isFalse);
          },
        );
      },
    );

    test('editable review reuses paginated overflow scrolling and focus-following scroll', () async {
      await testNocterm('editable review overflow', size: const Size(40, 10), (
        tester,
      ) async {
        final controller = FormController();
        await tester.pumpComponent(
          PaginatedForm(
            controller: controller,
            review: const PaginatedFormReview(
              presentation: PaginatedFormReviewPresentation.editable,
            ),
            onSuccess: (_) => null,
            fieldSets: const [
              FieldSet(
                name: 'One',
                children: [
                  TestTextField(label: 'field0', initialValue: 'value0'),
                ],
              ),
              FieldSet(
                name: 'Two',
                children: [
                  TestTextField(label: 'field1', initialValue: 'value1'),
                ],
              ),
              FieldSet(
                name: 'Three',
                children: [
                  TestTextField(label: 'field2', initialValue: 'value2'),
                ],
              ),
              FieldSet(
                name: 'Four',
                children: [
                  TestTextField(label: 'field3', initialValue: 'value3'),
                ],
              ),
              FieldSet(
                name: 'Five',
                children: [
                  TestTextField(label: 'field4', initialValue: 'value4'),
                ],
              ),
            ],
          ),
        );

        controller.setActiveFieldSet(5);
        await tester.pump();
        expect(tester.terminalState.containsText('value0'), isTrue);
        expect(tester.terminalState.containsText('value4'), isFalse);

        for (var i = 0; i < 4; i++) {
          await tester.sendArrowDown();
        }
        expect(tester.terminalState.containsText('value4'), isTrue);

        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.keyX,
            modifiers: ModifierKeys(ctrl: true),
          ),
        );
        await tester.sendKey(LogicalKey.end);
        expect(tester.terminalState.containsText('value4'), isTrue);
        await tester.sendKey(LogicalKey.home);
        expect(tester.terminalState.containsText('value0'), isTrue);
      });
    });

    test(
      'editable row movement treats wrapped rows as one logical row',
      () async {
        await testNocterm('editable wrapped row', size: const Size(24, 24), (
          tester,
        ) async {
          final controller = FormController();
          await tester.pumpComponent(
            PaginatedForm(
              controller: controller,
              review: const PaginatedFormReview(
                presentation: PaginatedFormReviewPresentation.editable,
              ),
              onSuccess: (_) => null,
              fieldSets: const [
                FieldSet(
                  name: 'First',
                  children: [
                    TestTextField(
                      label: 'long',
                      initialValue: 'abcdefghijklmnopqrstuvwxyz',
                    ),
                  ],
                ),
                FieldSet(
                  name: 'Second',
                  children: [TestTextField(label: 'next')],
                ),
              ],
            ),
          );

          controller.setActiveFieldSet(2);
          await tester.pump();
          expect(tester.terminalState.containsText('long'), isTrue);
          expect(tester.terminalState.containsText('abcdefghi'), isTrue);
          expect(tester.terminalState.containsText('stuvwxyz'), isTrue);

          await tester.sendArrowDown();
          await tester.sendEnter();
          expect(controller.activeFieldSetIndex, 1);
          expect(tester.terminalState.containsText('Step 2/3:'), isTrue);
        });
      },
    );
  });

  test('ASCII Review Spine uses neutral fallback for JSON and attrs grammar otherwise', () async {
    await testNocterm('review spine json fallback', size: const Size(72, 24), (
      tester,
    ) async {
      await tester.pumpComponent(
        AsciiThemeScope(
          profile: AsciiThemePresets.reviewSpine,
          child: FormReview.fixed(values: const {'name': 'Ada'}),
        ),
      );

      final output = tester.terminalState.getText();
      expect(output, contains('"name": "Ada"'));
      expect(output, isNot(contains('name | Ada')));
      expect(output, isNot(contains('SIGNATURE:')));
    });

    await testNocterm('review spine attrs', size: const Size(72, 24), (
      tester,
    ) async {
      await tester.pumpComponent(
        AsciiThemeScope(
          profile: AsciiThemePresets.reviewSpine,
          child: FormReview.fixed(
            presentation: FormReviewPresentation.attrs,
            sensitiveLabels: const {'secret'},
            values: const {'name': 'Ada', 'secret': 'token'},
          ),
        ),
      );

      final output = normalizedOutput(tester);
      expect(output, contains('name   = Ada'));
      expect(output, contains('secret = ********'));
      expect(output, contains('SIGNATURE:'));
      expect(output, isNot(contains('name | Ada')));
    });
  });

  test('paginated review type rejects invalid placement', () async {
    expect(await mountErrors(const PaginatedFormReview()), isNotEmpty);
    expect(
      await mountErrors(
        SingleForm(
          onSuccess: (_) => null,
          children: const [
            TestTextField(label: 'name'),
            PaginatedFormReview(),
          ],
        ),
      ),
      isNotEmpty,
    );
  });
}

class _ReviewObject {
  const _ReviewObject();

  @override
  String toString() => 'review-object';
}
