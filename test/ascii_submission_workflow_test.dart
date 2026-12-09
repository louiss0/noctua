import 'dart:async';

import 'package:nocterm/nocterm.dart' show NoctermTester, Text, testNocterm;
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

Future<void> settleAsync(NoctermTester tester) async {
  await Future<void>.delayed(Duration.zero);
  await tester.pump();
}

void expectAsciiAfterRemovingUserText(String output, List<String> userText) {
  var chromeOnly = output;
  for (final text in userText) {
    chromeOnly = chromeOnly.replaceAll(text, '');
  }
  for (final rune in chromeOnly.runes) {
    if (rune == 0x0a) continue;
    expect(
      rune,
      lessThanOrEqualTo(0x7f),
      reason: 'Noctua-owned chrome emitted a non-ASCII rune',
    );
  }
}

void main() {
  group('ASCII submission workflow validation chrome', () {
    test(
      'validation issues use strict ASCII neutral chrome and skin markers',
      () async {
        await testNocterm('ascii workflow validation chrome', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child:
                  SubmissionWorkflow<
                    Map<String, Object?>,
                    Map<String, Object?>,
                    Map<String, Object?>
                  >(
                    validate: (_) => const ValidationFailure([
                      ValidationIssue(label: 'name', message: 'Required'),
                    ]),
                    builder: (submit, formController, isBusy) => SingleForm(
                      controller: formController,
                      onSubmit: submit,
                      children: const [TextInput(label: 'name')],
                    ),
                  ),
            ),
          );

          await tester.sendTab();
          await tester.sendEnter();
          await settleAsync(tester);

          final output = tester.terminalState.getText();
          expect(output, contains('- name: Required'));
          expect(output, contains('[ Focus name ]'));
          expect(output, isNot(contains('•')));
          final validationTopRule = tester.terminalState.getTextAt(
            0,
            0,
            length: 80,
          )!;
          expect(validationTopRule, startsWith('+'));
          for (final rune in validationTopRule.runes) {
            expect(rune, lessThanOrEqualTo(0x7f));
          }
        });
      },
    );
    test(
      'validation chrome resolves frame and issue markers from the active skin',
      () async {
        await testNocterm('ascii validation skin glyphs', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.starConsole,
              child: const ValidationSummary(
                issues: [ValidationIssue(label: 'name', message: 'Required')],
              ),
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains('* name: Required'));
          expect(output, isNot(contains('- name: Required')));
          expect(tester.terminalState.getTextAt(0, 0, length: 1), '*');
        });
      },
    );

    test(
      'strict validation chrome preserves user-supplied Unicode exactly',
      () async {
        await testNocterm('ascii validation unicode user text', (tester) async {
          const userTitle = 'Problèmes 雪';
          const userMessage = 'Le nom 雪 est requis — immédiatement';
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.classicPlus,
              child: ValidationSummary(
                title: userTitle,
                issues: [ValidationIssue(message: userMessage)],
              ),
            ),
          );

          final output = tester.terminalState.getText();
          expect(output, contains(userTitle));
          expect(output, contains(userMessage));
          expect(output, contains('- $userMessage'));
          expect(output, isNot(contains('•')));
          expectAsciiAfterRemovingUserText(output, const [
            userTitle,
            userMessage,
          ]);
        });
      },
    );

    test(
      'Unicode field labels survive issue rows and focus action chrome',
      () async {
        await testNocterm('ascii validation unicode labels', (tester) async {
          const label = 'nom 雪';
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemeProfile(
                skin: AsciiSkins.caretGate,
                shellTreatment: AsciiShellTreatment.triageConsole,
              ),
              child:
                  SubmissionWorkflow<
                    Map<String, Object?>,
                    Map<String, Object?>,
                    Map<String, Object?>
                  >(
                    validate: (_) => const ValidationFailure([
                      ValidationIssue(label: label, message: 'requis 雪'),
                    ]),
                    builder: (submit, formController, isBusy) => SingleForm(
                      controller: formController,
                      onSubmit: submit,
                      children: const [TextInput(label: label)],
                    ),
                  ),
            ),
          );

          await tester.sendTab();
          await tester.sendEnter();
          await settleAsync(tester);

          final output = tester.terminalState.getText();
          expect(output, contains('- nom 雪: requis 雪'));
          expect(output, contains('< Focus nom 雪 >'));
        });
      },
    );

    test(
      'Triage Console frames validation summaries as counted incident panels',
      () async {
        await testNocterm('ascii triage console', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.triageConsole,
              child:
                  SubmissionWorkflow<
                    Map<String, Object?>,
                    Map<String, Object?>,
                    Map<String, Object?>
                  >(
                    validate: (_) => const ValidationFailure([
                      ValidationIssue(label: 'name', message: 'Required'),
                      ValidationIssue(
                        label: 'email',
                        message: 'Invalid format',
                      ),
                    ]),
                    builder: (submit, formController, isBusy) => SingleForm(
                      controller: formController,
                      onSubmit: submit,
                      children: const [
                        TextInput(label: 'name'),
                        EmailInput(label: 'email'),
                      ],
                    ),
                  ),
            ),
          );

          await tester.sendTab();
          await tester.sendTab();
          await tester.sendEnter();
          await settleAsync(tester);

          final output = tester.terminalState.getText();
          expect(output, contains('[ 2 ISSUES ]'));
          expect(output, contains('- name: Required'));
          expect(output, contains('- email: Invalid format'));
          expect(output, contains('[ Focus name ]'));
          expect(output, contains('[ Focus email ]'));
        });
      },
    );
  });

  group('ASCII submission workflow status chrome', () {
    test('busy status uses strict ASCII skin frames, progress glyphs, and cancel actions', () async {
      await testNocterm('ascii workflow busy status', (tester) async {
        final validationCompleter =
            Completer<ValidationResult<Map<String, Object?>>>();
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.caretGate,
            child:
                SubmissionWorkflow<
                  Map<String, Object?>,
                  Map<String, Object?>,
                  Map<String, Object?>
                >(
                  validate: (_) => validationCompleter.future,
                  onCancel: () {},
                  builder: (submit, formController, isBusy) => SingleForm(
                    controller: formController,
                    onSubmit: submit,
                    children: const [TextInput(label: 'name')],
                  ),
                ),
          ),
        );

        await tester.sendTab();
        await tester.sendEnter();
        await tester.pump();

        final output = tester.terminalState.getText();
        expect(output, contains('Validating submission...'));
        expect(output, contains('< Cancel >'));
        expect(output, isNot(contains('[ Cancel ]')));
        expect(output, isNot(contains('█')));
        expect(output, isNot(contains('░')));

        for (var y = 0; y < 4; y++) {
          final line = tester.terminalState.getTextAt(0, y, length: 80)!;
          for (final rune in line.runes) {
            expect(
              rune,
              lessThanOrEqualTo(0x7f),
              reason: 'busy status line $y emitted non-ASCII chrome: $line',
            );
          }
        }
        expect(tester.terminalState.getTextAt(0, 0, length: 1), '<');

        validationCompleter.complete(const ValidationFailure([]));
        await settleAsync(tester);
      });
    });
    test('default success chrome is framed in strict ASCII without exposing secrets', () async {
      await testNocterm('ascii workflow success chrome', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.classicPlus,
            child:
                SubmissionWorkflow<
                  Map<String, Object?>,
                  Map<String, Object?>,
                  Map<String, Object?>
                >(
                  validate: ValidationSuccess.new,
                  builder: (submit, formController, isBusy) => SingleForm(
                    controller: formController,
                    onSubmit: submit,
                    children: const [PasswordInput(label: 'password')],
                  ),
                ),
          ),
        );

        await tester.enterText('super-secret-value');
        await tester.sendTab();
        await tester.sendEnter();
        await settleAsync(tester);

        final output = tester.terminalState.getText();
        expect(output, contains('Submission completed.'));
        expect(output, contains('[ Submit another ]'));
        expect(output, isNot(contains('super-secret-value')));
        expect(tester.terminalState.getTextAt(0, 0, length: 1), '+');
        for (var y = 0; y < 5; y++) {
          final line = tester.terminalState.getTextAt(0, y, length: 80)!;
          for (final rune in line.runes) {
            expect(
              rune,
              lessThanOrEqualTo(0x7f),
              reason: 'success line $y emitted non-ASCII chrome: $line',
            );
          }
        }
      });
    });

    test('sensitive values remain masked with ASCII glyphs while validation feedback is visible', () async {
      await testNocterm('ascii workflow sensitive display', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.classicPlus,
            child:
                SubmissionWorkflow<
                  Map<String, Object?>,
                  Map<String, Object?>,
                  Map<String, Object?>
                >(
                  validate: (_) => const ValidationFailure([
                    ValidationIssue(label: 'password', message: 'Too weak'),
                  ]),
                  builder: (submit, formController, isBusy) => SingleForm(
                    controller: formController,
                    onSubmit: submit,
                    children: const [
                      PasswordInput(label: 'password', initialValue: 'secret'),
                    ],
                  ),
                ),
          ),
        );

        await tester.sendTab();
        await tester.sendEnter();
        await settleAsync(tester);

        final output = tester.terminalState.getText();
        expect(output, contains('Too weak'));
        expect(output, contains('******'));
        expect(output, isNot(contains('••••••')));
        expect(output, isNot(contains('secret')));
      });
    });
  });

  group('Pipeline Runner submission workflow treatment', () {
    test(
      'maps the honest validation stage while validation is pending',
      () async {
        await testNocterm('ascii pipeline validating', (tester) async {
          final validationCompleter =
              Completer<ValidationResult<Map<String, Object?>>>();
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.pipelineRunner,
              child:
                  SubmissionWorkflow<
                    Map<String, Object?>,
                    Map<String, Object?>,
                    Map<String, Object?>
                  >(
                    validate: (_) => validationCompleter.future,
                    builder: (submit, formController, isBusy) => SingleForm(
                      controller: formController,
                      onSubmit: submit,
                      children: const [TextInput(label: 'name')],
                    ),
                  ),
            ),
          );

          await tester.sendTab();
          await tester.sendEnter();
          await tester.pump();

          final output = tester.terminalState.getText();
          expect(output, contains('PIPELINE'));
          expect(
            output,
            contains('[x] edit => [>] validate => [ ] submit => [ ] done'),
          );

          validationCompleter.complete(const ValidationFailure([]));
          await settleAsync(tester);
        });
      },
    );
    test(
      'maps the working stage while the submission operation is pending',
      () async {
        await testNocterm('ascii pipeline working', (tester) async {
          final operationCompleter = Completer<String>();
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.pipelineRunner,
              child: SubmissionWorkflow<Map<String, Object?>, String, String>(
                validate: (values) => ValidationSuccess('${values['name']}'),
                operation: (_) => operationCompleter.future,
                builder: (submit, formController, isBusy) => SingleForm(
                  controller: formController,
                  onSubmit: submit,
                  children: const [TextInput(label: 'name')],
                ),
              ),
            ),
          );

          await tester.enterText('Ada');
          await tester.sendTab();
          await tester.sendEnter();
          await tester.pump();

          final output = tester.terminalState.getText();
          expect(output, contains('Submitting...'));
          expect(
            output,
            contains('[x] edit => [x] validate => [>] submit => [ ] done'),
          );

          operationCompleter.complete('ok');
          await settleAsync(tester);
        });
      },
    );
    test(
      'marks the submit stage failed while preserving the retry action',
      () async {
        await testNocterm('ascii pipeline operation failure', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.pipelineRunner,
              child: SubmissionWorkflow<Map<String, Object?>, String, String>(
                validate: (values) => ValidationSuccess('${values['name']}'),
                operation: (_) async => throw StateError('offline'),
                builder: (submit, formController, isBusy) => SingleForm(
                  controller: formController,
                  onSubmit: submit,
                  children: const [TextInput(label: 'name')],
                ),
              ),
            ),
          );

          await tester.enterText('Ada');
          await tester.sendTab();
          await tester.sendEnter();
          await settleAsync(tester);

          final output = tester.terminalState.getText();
          expect(output, contains('PIPELINE'));
          expect(output, contains('Operation failed:'));
          expect(output, contains('offline'));
          expect(
            output,
            contains('[x] edit => [x] validate => [!] submit => [ ] done'),
          );
          expect(output, contains('[ Retry ]'));
          for (var y = 0; y < 7; y++) {
            final line = tester.terminalState.getTextAt(0, y, length: 80)!;
            for (final rune in line.runes) {
              expect(
                rune,
                lessThanOrEqualTo(0x7f),
                reason:
                    'failure status line $y emitted non-ASCII chrome: $line',
              );
            }
          }
        });
      },
    );
    test(
      'marks validation failed when the validation operation throws',
      () async {
        await testNocterm('ascii pipeline validation exception', (
          tester,
        ) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.pipelineRunner,
              child:
                  SubmissionWorkflow<
                    Map<String, Object?>,
                    Map<String, Object?>,
                    Map<String, Object?>
                  >(
                    validate: (_) =>
                        throw StateError('validation backend unavailable'),
                    builder: (submit, formController, isBusy) => SingleForm(
                      controller: formController,
                      onSubmit: submit,
                      children: const [TextInput(label: 'name')],
                    ),
                  ),
            ),
          );

          await tester.sendTab();
          await tester.sendEnter();
          await settleAsync(tester);

          final output = tester.terminalState.getText();
          expect(output, contains('validation backend unavailable'));
          expect(
            output,
            contains('[x] edit => [!] validate => [ ] submit => [ ] done'),
          );
          expect(output, isNot(contains('[ Retry ]')));
        });
      },
    );

    test(
      'marks validation failed while keeping issue details visible',
      () async {
        await testNocterm('ascii pipeline validation failure', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.pipelineRunner,
              child:
                  SubmissionWorkflow<
                    Map<String, Object?>,
                    Map<String, Object?>,
                    Map<String, Object?>
                  >(
                    validate: (_) => const ValidationFailure([
                      ValidationIssue(label: 'name', message: 'Required'),
                    ]),
                    builder: (submit, formController, isBusy) => SingleForm(
                      controller: formController,
                      onSubmit: submit,
                      children: const [TextInput(label: 'name')],
                    ),
                  ),
            ),
          );

          await tester.sendTab();
          await tester.sendEnter();
          await settleAsync(tester);

          final output = tester.terminalState.getText();
          expect(output, contains('PIPELINE'));
          expect(
            output,
            contains('[x] edit => [!] validate => [ ] submit => [ ] done'),
          );
          expect(output, contains('- name: Required'));
          expect(output, contains('[ Focus name ]'));
        });
      },
    );
    test(
      'marks every lifecycle stage done on the completion surface',
      () async {
        await testNocterm('ascii pipeline success', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.pipelineRunner,
              child: SubmissionWorkflow<Map<String, Object?>, String, String>(
                validate: (values) => ValidationSuccess('${values['name']}'),
                operation: (validated) => 'saved:$validated',
                builder: (submit, formController, isBusy) => SingleForm(
                  controller: formController,
                  onSubmit: submit,
                  children: const [TextInput(label: 'name')],
                ),
              ),
            ),
          );

          await tester.enterText('Ada');
          await tester.sendTab();
          await tester.sendEnter();
          await settleAsync(tester);

          final output = tester.terminalState.getText();
          expect(output, contains('PIPELINE COMPLETE'));
          expect(
            output,
            contains('[x] edit => [x] validate => [x] submit => [x] done'),
          );
          expect(output, contains('Submission completed.'));
          expect(output, contains('[ Submit another ]'));
        });
      },
    );
  });

  group('Mission Control submission workflow treatment', () {
    test(
      'brands the existing busy progress surface without inventing counters',
      () async {
        await testNocterm('ascii mission control busy', (tester) async {
          final validationCompleter =
              Completer<ValidationResult<Map<String, Object?>>>();
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.missionControl,
              child:
                  SubmissionWorkflow<
                    Map<String, Object?>,
                    Map<String, Object?>,
                    Map<String, Object?>
                  >(
                    validate: (_) => validationCompleter.future,
                    onCancel: () {},
                    builder: (submit, formController, isBusy) => SingleForm(
                      controller: formController,
                      onSubmit: submit,
                      children: const [TextInput(label: 'name')],
                    ),
                  ),
            ),
          );

          await tester.sendTab();
          await tester.sendEnter();
          await tester.pump();

          final output = tester.terminalState.getText();
          expect(output, contains('MISSION STATUS'));
          expect(output, contains('Validating submission...'));
          expect(output, contains('[ Cancel ]'));
          expect(output, isNot(contains('T-')));

          validationCompleter.complete(const ValidationFailure([]));
          await settleAsync(tester);
        });
      },
    );
    test('brands failure and completion surfaces while retry reuses the validated payload', () async {
      await testNocterm('ascii mission control retry lifecycle', (
        tester,
      ) async {
        var validateCalls = 0;
        var operationCalls = 0;
        final payloads = <String>[];
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemePresets.missionControl,
            child: SubmissionWorkflow<Map<String, Object?>, String, String>(
              validate: (values) {
                validateCalls++;
                return ValidationSuccess('validated:${values['name']}');
              },
              operation: (payload) {
                operationCalls++;
                payloads.add(payload);
                if (operationCalls == 1) {
                  throw StateError('offline');
                }
                return 'saved:$payload';
              },
              builder: (submit, formController, isBusy) => SingleForm(
                controller: formController,
                onSubmit: submit,
                children: const [TextInput(label: 'name')],
              ),
            ),
          ),
        );

        await tester.enterText('Ada');
        await tester.sendTab();
        await tester.sendEnter();
        await settleAsync(tester);

        var output = tester.terminalState.getText();
        expect(output, contains('MISSION FAULT'));
        expect(output, contains('offline'));
        expect(output, contains('[ Retry ]'));

        final retryMatch = tester.terminalState.findText('[ Retry ]').first;
        await tester.tap(retryMatch.x + 2, retryMatch.y);
        await tester.pump();
        await settleAsync(tester);

        output = tester.terminalState.getText();
        expect(validateCalls, 1);
        expect(operationCalls, 2);
        expect(payloads, ['validated:Ada', 'validated:Ada']);
        expect(output, contains('MISSION COMPLETE'));
        expect(output, contains('Submission completed.'));
      });
    });
  });

  group('Packet Tracker submission workflow treatment', () {
    test(
      'frames the busy status surface with restrained transfer chrome',
      () async {
        await testNocterm('ascii packet tracker validating', (tester) async {
          final validationCompleter =
              Completer<ValidationResult<Map<String, Object?>>>();
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.packetTracker,
              child:
                  SubmissionWorkflow<
                    Map<String, Object?>,
                    Map<String, Object?>,
                    Map<String, Object?>
                  >(
                    validate: (_) => validationCompleter.future,
                    builder: (submit, formController, isBusy) => SingleForm(
                      controller: formController,
                      onSubmit: submit,
                      children: const [TextInput(label: 'name')],
                    ),
                  ),
            ),
          );

          await tester.sendTab();
          await tester.sendEnter();
          await tester.pump();

          final output = tester.terminalState.getText();
          expect(output, contains('TRANSFER STATUS'));
          expect(output, contains('Validating submission...'));
          // The lifecycle line honestly maps the existing editing/validating/
          // working/succeeded phases. It never invents hop, relay, or
          // acknowledgement metadata.
          expect(
            output,
            contains('[x] edit --> [>] validate --> [ ] submit --> [ ] done'),
          );
          expect(output, isNot(contains('ACK')));
          expect(output, isNot(contains('relay')));
          expect(output, isNot(contains('hop')));

          validationCompleter.complete(const ValidationFailure([]));
          await settleAsync(tester);
        });
      },
    );

    test(
      'frames the failure surface while preserving the retry action',
      () async {
        await testNocterm('ascii packet tracker failure', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.packetTracker,
              child: SubmissionWorkflow<Map<String, Object?>, String, String>(
                validate: (values) => ValidationSuccess('${values['name']}'),
                operation: (_) async => throw StateError('offline'),
                builder: (submit, formController, isBusy) => SingleForm(
                  controller: formController,
                  onSubmit: submit,
                  children: const [TextInput(label: 'name')],
                ),
              ),
            ),
          );

          await tester.enterText('Ada');
          await tester.sendTab();
          await tester.sendEnter();
          await settleAsync(tester);

          final output = tester.terminalState.getText();
          expect(output, contains('TRANSFER STATUS'));
          expect(output, contains('Operation failed:'));
          expect(output, contains('offline'));
          expect(
            output,
            contains('[x] edit --> [x] validate --> [!] submit --> [ ] done'),
          );
          expect(output, contains('[ Retry ]'));
        });
      },
    );

    test(
      'frames the completion surface without inventing delivery metadata',
      () async {
        await testNocterm('ascii packet tracker success', (tester) async {
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.packetTracker,
              child: SubmissionWorkflow<Map<String, Object?>, String, String>(
                validate: (values) => ValidationSuccess('${values['name']}'),
                operation: (validated) => 'saved:$validated',
                builder: (submit, formController, isBusy) => SingleForm(
                  controller: formController,
                  onSubmit: submit,
                  children: const [TextInput(label: 'name')],
                ),
              ),
            ),
          );

          await tester.enterText('Ada');
          await tester.sendTab();
          await tester.sendEnter();
          await settleAsync(tester);

          final output = tester.terminalState.getText();
          expect(output, contains('TRANSFER COMPLETE'));
          expect(
            output,
            contains('[x] edit --> [x] validate --> [x] submit --> [x] done'),
          );
          expect(output, contains('Submission completed.'));
          expect(output, contains('[ Submit another ]'));
          expect(output, isNot(contains('ACK')));
        });
      },
    );
  });

  group('ASCII submission workflow interaction regression', () {
    test('Triage focus action reveals the invalid field, preserves answers, and allows correction', () async {
      await testNocterm('ascii triage focus regression', (tester) async {
        await tester.pumpComponent(
          AsciiThemeScope(
            profile: AsciiThemeProfile(
              skin: AsciiSkins.caretGate,
              shellTreatment: AsciiShellTreatment.triageConsole,
            ),
            child: SubmissionWorkflow<Map<String, Object?>, String, String>(
              validate: (values) {
                final email = (values['email'] as String?) ?? '';
                if (!email.contains('@')) {
                  return const ValidationFailure([
                    ValidationIssue(
                      label: 'email',
                      message: 'Enter a valid email',
                    ),
                  ]);
                }
                return ValidationSuccess('${values['name']} <$email>');
              },
              successBuilder: (context, result, reset) =>
                  Text('Registered: $result'),
              builder: (submit, formController, isBusy) => SingleForm(
                controller: formController,
                onSubmit: submit,
                children: const [
                  TextInput(label: 'name'),
                  EmailInput(label: 'email'),
                ],
              ),
            ),
          ),
        );

        await tester.enterText('Ada');
        await tester.sendTab();
        await tester.enterText('bad');
        await tester.sendTab();
        await tester.sendEnter();
        await settleAsync(tester);

        var output = tester.terminalState.getText();
        expect(output, contains('[ 1 ISSUE ]'));
        expect(output, contains('< Focus email >'));
        expect(output, contains('bad'));

        final focusMatch = tester.terminalState
            .findText('< Focus email >')
            .first;
        await tester.tap(focusMatch.x + 2, focusMatch.y);
        await tester.pump();

        await tester.enterText('@example.com');
        await tester.sendTab();
        await tester.sendEnter();
        await settleAsync(tester);

        output = tester.terminalState.getText();
        expect(output, contains('Registered: Ada <bad@example.com>'));
      });
    });
    test(
      'cancel action keeps cancellation order and ignores stale completion',
      () async {
        await testNocterm('ascii workflow cancel regression', (tester) async {
          var cancelHookCalls = 0;
          final operationCompleter = Completer<String>();
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemeProfile(
                skin: AsciiSkins.caretGate,
                shellTreatment: AsciiShellTreatment.pipelineRunner,
              ),
              child: SubmissionWorkflow<Map<String, Object?>, String, String>(
                validate: (values) => ValidationSuccess('${values['name']}'),
                operation: (_) => operationCompleter.future,
                onCancel: () {
                  cancelHookCalls++;
                },
                successBuilder: (context, result, reset) =>
                    Text('Done: $result'),
                builder: (submit, formController, isBusy) => SingleForm(
                  controller: formController,
                  onSubmit: submit,
                  children: const [TextInput(label: 'name')],
                ),
              ),
            ),
          );

          await tester.enterText('Ada');
          await tester.sendTab();
          await tester.sendEnter();
          await tester.pump();

          expect(tester.terminalState.containsText('PIPELINE'), isTrue);
          expect(tester.terminalState.containsText('< Cancel >'), isTrue);

          await tester.sendTab();
          await tester.sendEnter();
          await tester.pump();

          expect(cancelHookCalls, 1);
          expect(tester.terminalState.containsText('< Cancel >'), isFalse);

          operationCompleter.complete('stale-result');
          await settleAsync(tester);
          expect(
            tester.terminalState.containsText('Done: stale-result'),
            isFalse,
          );
        });
      },
    );
    test(
      'rotating forms remain locked while ASCII workflow work is pending',
      () async {
        await testNocterm('ascii rotating workflow lock regression', (
          tester,
        ) async {
          final validationCompleter = Completer<ValidationResult<String>>();
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.pipelineRunner,
              child: SubmissionWorkflow<RotatingFormSubmission, String, String>(
                submissionLabel: (submission) => submission.formName,
                validate: (_) => validationCompleter.future,
                successBuilder: (context, result, reset) => Text('Saved'),
                builder: (submit, formController, isBusy) => RotatingForm(
                  controller: formController,
                  rotationEnabled: !isBusy,
                  onSubmit: submit,
                  fieldSets: const [
                    FieldSet(
                      name: 'Staging',
                      children: [TextInput(label: 'name')],
                    ),
                    FieldSet(
                      name: 'Production',
                      children: [TextInput(label: 'name')],
                    ),
                  ],
                ),
              ),
            ),
          );

          await tester.enterText('api-svc');
          await tester.sendTab();
          await tester.sendEnter();
          await tester.pump();

          expect(
            tester.terminalState.containsText(
              'Validating submission... (Staging)',
            ),
            isTrue,
          );

          final productionMatch = tester.terminalState
              .findText('Production')
              .first;
          await tester.tap(productionMatch.x + 1, productionMatch.y);
          await tester.pump();
          expect(tester.terminalState.containsText('api-svc'), isTrue);

          final nextMatch = tester.terminalState
              .findText('[ Next form ]')
              .first;
          await tester.tap(nextMatch.x + 2, nextMatch.y);
          await tester.pump();
          expect(tester.terminalState.containsText('api-svc'), isTrue);

          validationCompleter.complete(
            const ValidationFailure([
              ValidationIssue(label: 'name', message: 'Reserved name'),
            ]),
          );
          await settleAsync(tester);
          expect(tester.terminalState.containsText('Reserved name'), isTrue);

          final unlockedProductionMatch = tester.terminalState
              .findText('Production')
              .first;
          await tester.tap(
            unlockedProductionMatch.x + 1,
            unlockedProductionMatch.y,
          );
          await tester.pump();
          await tester.pump();
          expect(tester.terminalState.containsText('api-svc'), isFalse);
        });
      },
    );
  });

  group('ASCII submission workflow fallback', () {
    test(
      'unsupported shell treatments use neutral strict ASCII workflow chrome',
      () async {
        final unsupportedTreatments = AsciiShellTreatment.values.where(
          (treatment) => !const {
            AsciiShellTreatment.triageConsole,
            AsciiShellTreatment.pipelineRunner,
            AsciiShellTreatment.missionControl,
          }.contains(treatment),
        );

        for (final treatment in unsupportedTreatments) {
          await testNocterm('ascii workflow fallback ${treatment.name}', (
            tester,
          ) async {
            final validationCompleter =
                Completer<ValidationResult<Map<String, Object?>>>();
            await tester.pumpComponent(
              AsciiThemeScope(
                profile: AsciiThemeProfile(shellTreatment: treatment),
                child:
                    SubmissionWorkflow<
                      Map<String, Object?>,
                      Map<String, Object?>,
                      Map<String, Object?>
                    >(
                      validate: (_) => validationCompleter.future,
                      builder: (submit, formController, isBusy) => SingleForm(
                        controller: formController,
                        onSubmit: submit,
                        children: const [TextInput(label: 'name')],
                      ),
                    ),
              ),
            );

            await tester.sendTab();
            await tester.sendEnter();
            await tester.pump();

            final output = tester.terminalState.getText();
            expect(output, contains('Validating submission...'));
            final statusOutput = List.generate(
              4,
              (y) => tester.terminalState.getTextAt(0, y, length: 80)!,
            ).join('\n');
            expect(statusOutput, isNot(contains('ACK')));
            expect(statusOutput, isNot(contains('(source)')));
            expect(statusOutput, isNot(contains('relay')));
            expect(statusOutput, isNot(contains('TODO')));
            expect(statusOutput, isNot(contains('DOING')));
            expect(statusOutput, isNot(contains('DONE')));
            expect(statusOutput, isNot(contains('(o o)')));
            expect(statusOutput, isNot(contains('PIPELINE')));
            expect(statusOutput, isNot(contains('MISSION')));
            expect(tester.terminalState.getTextAt(0, 0, length: 1), '+');
            for (final rune in statusOutput.runes) {
              if (rune == 0x0a) continue;
              expect(rune, lessThanOrEqualTo(0x7f));
            }

            validationCompleter.complete(const ValidationFailure([]));
            await settleAsync(tester);
          });
        }
      },
    );
  });

  group('submission workflow compatibility mode', () {
    test(
      'no ASCII scope preserves Unicode validation, frame, and progress chrome',
      () async {
        await testNocterm('workflow unicode compatibility', (tester) async {
          final validationCompleter =
              Completer<ValidationResult<Map<String, Object?>>>();
          await tester.pumpComponent(
            SubmissionWorkflow<
              Map<String, Object?>,
              Map<String, Object?>,
              Map<String, Object?>
            >(
              validate: (_) => validationCompleter.future,
              builder: (submit, formController, isBusy) => SingleForm(
                controller: formController,
                onSubmit: submit,
                children: const [TextInput(label: 'name')],
              ),
            ),
          );

          await tester.sendTab();
          await tester.sendEnter();
          await tester.pump();

          var output = tester.terminalState.getText();
          expect(output, contains('┌'));
          expect(output, contains('█'));
          expect(output, contains('░'));

          validationCompleter.complete(
            const ValidationFailure([
              ValidationIssue(label: 'name', message: 'Required'),
            ]),
          );
          await settleAsync(tester);

          output = tester.terminalState.getText();
          expect(output, contains('• name: Required'));
          expect(output, isNot(contains('- name: Required')));
        });
      },
    );
    test(
      'host status and success builders keep precedence over ASCII treatments',
      () async {
        await testNocterm('ascii workflow builder precedence', (tester) async {
          final validationCompleter = Completer<ValidationResult<String>>();
          await tester.pumpComponent(
            AsciiThemeScope(
              profile: AsciiThemePresets.pipelineRunner,
              child: SubmissionWorkflow<Map<String, Object?>, String, String>(
                validate: (_) => validationCompleter.future,
                statusBuilder: (context, state, controller, formController) =>
                    const Text('HOST STATUS — custom'),
                successBuilder: (context, result, reset) =>
                    const Text('HOST SUCCESS — custom'),
                builder: (submit, formController, isBusy) => SingleForm(
                  controller: formController,
                  onSubmit: submit,
                  children: const [TextInput(label: 'name')],
                ),
              ),
            ),
          );

          await tester.sendTab();
          await tester.sendEnter();
          await tester.pump();

          var output = tester.terminalState.getText();
          expect(output, contains('HOST STATUS — custom'));
          expect(output, isNot(contains('PIPELINE')));

          validationCompleter.complete(const ValidationSuccess('ok'));
          await settleAsync(tester);

          output = tester.terminalState.getText();
          expect(output, contains('HOST SUCCESS — custom'));
          expect(output, isNot(contains('PIPELINE COMPLETE')));
        });
      },
    );
  });
}
