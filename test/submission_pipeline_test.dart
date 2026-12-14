import 'dart:async';

import 'package:nocterm/nocterm.dart' hide isEmpty, isNotEmpty;
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

Future<void> _settle(NoctermTester tester) async {
  await Future<void>.delayed(Duration.zero);
  await tester.pump();
}

const _shiftTab = KeyboardEvent(
  logicalKey: LogicalKey.tab,
  modifiers: ModifierKeys(shift: true),
);

void main() {
  group('form-owned submission pipeline', () {
    test(
      'validation failures keep the form editable and never call onSuccess',
      () async {
        await testNocterm('pipeline validation failure', (tester) async {
          var successCalls = 0;
          final validation = Completer<ValidationResult>();

          await tester.pumpComponent(
            SingleForm(
              validate: (_) => validation.future,
              onSuccess: (_) {
                successCalls++;
                return 'done';
              },
              children: const [TextInput(label: 'name')],
            ),
          );

          await tester.enterText('Ada');
          await tester.sendTab();
          await tester.sendEnter();
          await tester.pump();
          expect(
            tester.terminalState.containsText('Validating submission...'),
            isTrue,
          );

          // Editing stays enabled while validation is pending.
          await tester.sendKeyEvent(_shiftTab);
          await tester.enterText('!');
          expect(tester.terminalState.containsText('Ada!'), isTrue);

          validation.complete(
            const ValidationFailure([
              ValidationIssue(label: 'name', message: 'Name is taken'),
            ]),
          );
          await _settle(tester);

          expect(successCalls, 0);
          expect(tester.terminalState.containsText('Name is taken'), isTrue);
          expect(
            tester.terminalState.containsText('Validation issues:'),
            isTrue,
          );
          expect(tester.terminalState.containsText('Ada!'), isTrue);
        });
      },
    );

    test(
      'onSuccess receives the same fixed submission captured at Submit',
      () async {
        await testNocterm('pipeline fixed submission', (tester) async {
          final validation = Completer<ValidationResult>();
          Map<String, Object?>? validated;
          Map<String, Object?>? succeeded;

          await tester.pumpComponent(
            SingleForm(
              validate: (values) {
                validated = values;
                return validation.future;
              },
              onSuccess: (values) {
                succeeded = values;
                return 'Saved ${values['name']}';
              },
              children: const [TextInput(label: 'name')],
            ),
          );

          await tester.enterText('Ada');
          await tester.sendTab();
          await tester.sendEnter();
          await tester.pump();

          await tester.sendKeyEvent(_shiftTab);
          await tester.enterText(' Lovelace');

          validation.complete(const ValidationSuccess());
          await _settle(tester);

          expect(succeeded, same(validated));
          expect(succeeded, {'name': 'Ada'});
          expect(tester.terminalState.containsText('Saved Ada'), isTrue);
          expect(tester.terminalState.containsText('Ada Lovelace'), isTrue);
        });
      },
    );

    test('runs onSuccess directly when no validator is supplied', () async {
      await testNocterm('pipeline without validation', (tester) async {
        final submissions = <Map<String, Object?>>[];
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (values) {
              submissions.add(values);
              return null;
            },
            children: const [TextInput(label: 'name')],
          ),
        );

        await tester.enterText('Ada');
        await tester.sendTab();
        await tester.sendEnter();
        await tester.pump();

        expect(submissions, [
          {'name': 'Ada'},
        ]);
        expect(tester.terminalState.containsText('Validating'), isFalse);
      });
    });

    test('blank success messages produce no success chrome', () async {
      await testNocterm('pipeline blank success', (tester) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => '   ',
            children: const [TextInput(label: 'name')],
          ),
        );
        await tester.sendTab();
        final before = tester.terminalState.getText();

        await tester.sendEnter();
        await _settle(tester);

        expect(tester.terminalState.getText(), before);
      });
    });

    test('custom validating and processing messages are displayed', () async {
      await testNocterm('pipeline custom messages', (tester) async {
        final validation = Completer<ValidationResult>();
        final processing = Completer<String?>();
        await tester.pumpComponent(
          SingleForm(
            validatingMessage: 'Checking answers...',
            processingMessage: 'Saving profile...',
            validate: (_) => validation.future,
            onSuccess: (_) => processing.future,
            children: const [TextInput(label: 'name')],
          ),
        );

        await tester.sendTab();
        await tester.sendEnter();
        await tester.pump();
        expect(
          tester.terminalState.containsText('Checking answers...'),
          isTrue,
        );

        validation.complete(const ValidationSuccess());
        await _settle(tester);
        expect(tester.terminalState.containsText('Saving profile...'), isTrue);

        processing.complete('Profile saved.');
        await _settle(tester);
        expect(tester.terminalState.containsText('Profile saved.'), isTrue);
        expect(tester.terminalState.containsText('Saving profile...'), isFalse);
      });
    });

    test(
      'validation exceptions are operational failures without retry',
      () async {
        await testNocterm('pipeline validation exception', (tester) async {
          await tester.pumpComponent(
            SingleForm(
              validate: (_) => throw StateError('Validator offline'),
              onSuccess: (_) => null,
              children: const [TextInput(label: 'name')],
            ),
          );

          await tester.enterText('Ada');
          await tester.sendTab();
          await tester.sendEnter();
          await tester.pump();

          expect(
            tester.terminalState.containsText('Operation failed:'),
            isTrue,
          );
          expect(
            tester.terminalState.containsText('Validator offline'),
            isTrue,
          );
          expect(tester.terminalState.containsText('[ Retry ]'), isFalse);
          expect(tester.terminalState.containsText('Ada'), isTrue);
        });
      },
    );

    test('ignores duplicate Submit activations while busy', () async {
      await testNocterm('pipeline duplicate submit', (tester) async {
        var validateCalls = 0;
        var successCalls = 0;
        final processing = Completer<String?>();

        await tester.pumpComponent(
          SingleForm(
            validate: (_) {
              validateCalls++;
              return const ValidationSuccess();
            },
            onSuccess: (_) {
              successCalls++;
              return processing.future;
            },
            children: const [TextInput(label: 'name')],
          ),
        );

        await tester.enterText('Ada');
        await tester.sendTab();
        await tester.sendEnter();
        await tester.pump();
        await tester.sendEnter();
        await tester.pump();

        expect(validateCalls, 1);
        expect(successCalls, 1);

        processing.complete('Saved: ok');
        await _settle(tester);
        expect(tester.terminalState.containsText('Saved: ok'), isTrue);
      });
    });

    test('retry reruns onSuccess with the same fixed submission until answers change', () async {
      await testNocterm('pipeline retry', (tester) async {
        var validateCalls = 0;
        final submissions = <Map<String, Object?>>[];

        await tester.pumpComponent(
          SingleForm(
            validate: (_) {
              validateCalls++;
              return const ValidationSuccess();
            },
            onSuccess: (values) async {
              submissions.add(values);
              if (submissions.length == 1) {
                throw Exception('Network timeout');
              }
              return 'created:${values['name']}';
            },
            children: const [TextInput(label: 'name')],
          ),
        );

        await tester.enterText('Ada');
        await tester.sendTab();
        await tester.sendEnter();
        await _settle(tester);

        expect(tester.terminalState.containsText('Network timeout'), isTrue);
        final retry = tester.terminalState.findText('[ Retry ]').first;
        await tester.tap(retry.x + 2, retry.y);
        await _settle(tester);

        expect(validateCalls, 1);
        expect(submissions, hasLength(2));
        expect(submissions[1], same(submissions[0]));
        expect(tester.terminalState.containsText('created:Ada'), isTrue);
      });
    });

    test('editing after a processing failure invalidates retry', () async {
      await testNocterm('pipeline retry invalidation', (tester) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => throw StateError('offline'),
            children: const [TextInput(label: 'name')],
          ),
        );

        await tester.enterText('Ada');
        await tester.sendTab();
        await tester.sendEnter();
        await _settle(tester);
        expect(tester.terminalState.containsText('[ Retry ]'), isTrue);

        await tester.sendKeyEvent(_shiftTab);
        await tester.enterText('x');
        await _settle(tester);
        expect(tester.terminalState.containsText('[ Retry ]'), isFalse);
      });
    });

    test(
      'cancellation invalidates pending work and stale completions are ignored',
      () async {
        await testNocterm('pipeline cancel', (tester) async {
          var cancelCalls = 0;
          final first = Completer<String?>();
          final second = Completer<String?>();
          var attempt = 0;

          await tester.pumpComponent(
            SingleForm(
              onSuccess: (_) {
                attempt++;
                return attempt == 1 ? first.future : second.future;
              },
              onCancel: () => cancelCalls++,
              children: const [TextInput(label: 'name')],
            ),
          );

          await tester.enterText('First');
          await tester.sendTab();
          await tester.sendEnter();
          await tester.pump();
          expect(tester.terminalState.containsText('[ Cancel ]'), isTrue);

          await tester.sendTab(); // Submit -> Cancel
          await tester.sendEnter();
          await tester.pump();

          expect(cancelCalls, 1);
          expect(tester.terminalState.containsText('[ Cancel ]'), isFalse);

          first.complete('Done: stale');
          await _settle(tester);
          expect(tester.terminalState.containsText('Done: stale'), isFalse);

          await tester.sendEnter(); // focus returned to Submit
          await tester.pump();
          second.complete('Done: fresh');
          await _settle(tester);
          expect(tester.terminalState.containsText('Done: fresh'), isTrue);
        });
      },
    );

    test('hides Cancel when no onCancel hook is supplied', () async {
      await testNocterm('pipeline no cancel', (tester) async {
        final processing = Completer<String?>();
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => processing.future,
            children: const [TextInput(label: 'name')],
          ),
        );

        await tester.sendTab();
        await tester.sendEnter();
        await tester.pump();

        expect(tester.terminalState.containsText('Processing'), isTrue);
        expect(tester.terminalState.containsText('[ Cancel ]'), isFalse);
        processing.complete(null);
        await _settle(tester);
      });
    });

    test(
      'unknown issue labels stay visible and nothing is written to stdout',
      () async {
        await testNocterm('pipeline unknown label', (tester) async {
          final printed = <String>[];
          await runZoned(
            () async {
              await tester.pumpComponent(
                SingleForm(
                  validate: (_) => const ValidationFailure([
                    ValidationIssue(
                      label: 'nonexistent',
                      message: 'Cross-field error',
                    ),
                  ]),
                  onSuccess: (_) => null,
                  children: const [PasswordInput(label: 'password')],
                ),
              );

              await tester.enterText('super-secret-value');
              await tester.sendTab();
              await tester.sendEnter();
              await tester.pump();

              final state = tester.terminalState;
              expect(state.containsText('Cross-field error'), isTrue);
              expect(state.containsText('[ Focus nonexistent ]'), isFalse);
              expect(state.containsText('super-secret-value'), isFalse);
            },
            zoneSpecification: ZoneSpecification(
              print: (_, _, _, line) => printed.add(line),
            ),
          );
          expect(printed, isEmpty);
        });
      },
    );
  });

  group('SingleForm pipeline', () {
    test(
      'focus actions focus the invalid field and correction succeeds',
      () async {
        await testNocterm('single pipeline focus', (tester) async {
          await tester.pumpComponent(
            SingleForm(
              validate: (values) {
                final email = (values['email'] as String?) ?? '';
                return email.contains('@')
                    ? const ValidationSuccess()
                    : const ValidationFailure([
                        ValidationIssue(
                          label: 'email',
                          message: 'Enter a valid email',
                        ),
                      ]);
              },
              onSuccess: (values) =>
                  'Registered: ${values['name']} <${values['email']}>',
              children: const [
                TextInput(label: 'name'),
                TextInput(label: 'email'),
              ],
            ),
          );

          await tester.enterText('Ada');
          await tester.sendTab();
          await tester.enterText('bad');
          await tester.sendTab();
          await tester.sendEnter();
          await tester.pump();

          final focus = tester.terminalState.findText('[ Focus email ]').first;
          await tester.tap(focus.x + 2, focus.y);
          await tester.pump();
          await tester.enterText('@example.com');
          await _settle(tester);

          await tester.sendTab(); // email -> Submit
          await tester.sendEnter();
          await _settle(tester);

          expect(
            tester.terminalState.containsText(
              'Registered: Ada <bad@example.com>',
            ),
            isTrue,
          );
        });
      },
    );
  });

  group('PaginatedForm pipeline', () {
    test('validates only on final Submit, reveals the invalid field set, and includes unvisited defaults', () async {
      await testNocterm('paginated pipeline', size: const Size(80, 30), (
        tester,
      ) async {
        var validateCalls = 0;
        await tester.pumpComponent(
          PaginatedForm(
            validate: (values) {
              validateCalls++;
              final email = (values['email'] as String?) ?? '';
              return email.contains('@')
                  ? const ValidationSuccess()
                  : const ValidationFailure([
                      ValidationIssue(
                        label: 'email',
                        message: 'Email must contain @',
                      ),
                    ]);
            },
            onSuccess: (values) async =>
                'Done: ${values['username']}|${values['email']}|'
                '${values['tier']}|${values['agree']}',
            fieldSets: [
              const FieldSet(
                name: 'Account',
                children: [
                  TextInput(label: 'username'),
                  TextInput(label: 'email'),
                ],
              ),
              FieldSet(
                name: 'Plan',
                children: [
                  Select<String>(
                    label: 'tier',
                    initialValue: 'pro',
                    options: const [
                      ChoiceOption(value: 'free', label: 'Free'),
                      ChoiceOption(value: 'pro', label: 'Pro'),
                    ],
                  ),
                ],
              ),
              const FieldSet(
                name: 'Confirm',
                children: [CheckboxField(label: 'agree', initialValue: true)],
              ),
            ],
          ),
        );

        await tester.enterText('ada');
        await tester.sendTab();
        await tester.enterText('invalid');
        await tester.sendTab(); // email -> Next
        await tester.sendEnter();
        await tester.pump();
        await tester.sendTab(); // tier -> Back
        await tester.sendTab(); // Back -> Next
        await tester.sendEnter();
        await tester.pump();
        expect(validateCalls, 0, reason: 'Next never validates');
        expect(tester.terminalState.containsText('Step 3/3: Confirm'), isTrue);

        await tester.sendTab(); // agree -> Back
        await tester.sendTab(); // Back -> Submit
        await tester.sendEnter();
        await tester.pump();
        expect(validateCalls, 1);
        expect(
          tester.terminalState.containsText('Email must contain @'),
          isTrue,
        );

        final focus = tester.terminalState.findText('[ Focus email ]').first;
        await tester.tap(focus.x + 2, focus.y);
        await tester.pump();
        expect(tester.terminalState.containsText('Step 1/3: Account'), isTrue);
        expect(tester.terminalState.containsText('ada'), isTrue);

        await tester.enterText('@example.com');
        await _settle(tester);
        await tester.sendTab(); // email -> Next
        await tester.sendEnter();
        await tester.pump();
        await tester.sendTab();
        await tester.sendTab();
        await tester.sendEnter();
        await tester.pump();
        await tester.sendTab();
        await tester.sendTab();
        await tester.sendEnter();
        await _settle(tester);

        expect(
          tester.terminalState.containsText(
            'Done: ada|invalid@example.com|pro|true',
          ),
          isTrue,
        );
      });
    });

    test('Back and Next stay enabled while processing is pending', () async {
      await testNocterm('paginated pending navigation', (tester) async {
        final processing = Completer<String?>();
        await tester.pumpComponent(
          PaginatedForm(
            onSuccess: (_) => processing.future,
            fieldSets: const [
              FieldSet(
                name: 'One',
                children: [TextInput(label: 'a')],
              ),
              FieldSet(
                name: 'Two',
                children: [TextInput(label: 'b')],
              ),
            ],
          ),
        );

        await tester.sendTab();
        await tester.sendEnter(); // Next
        await tester.pump();
        await tester.sendTab(); // b -> Back
        await tester.sendTab(); // Back -> Submit
        await tester.sendEnter();
        await tester.pump();
        expect(tester.terminalState.containsText('Processing'), isTrue);

        await tester.sendKeyEvent(_shiftTab); // Submit -> Back
        await tester.sendEnter();
        await tester.pump();
        expect(tester.terminalState.containsText('Step 1/2: One'), isTrue);

        processing.complete(null);
        await _settle(tester);
      });
    });
  });

  group('RotatingForm pipeline', () {
    test('locks rotation while pending, scopes feedback to the submitted field set, and unlocks afterwards', () async {
      await testNocterm('rotating pipeline', (tester) async {
        final validation = Completer<ValidationResult>();
        RotatingFormSubmission? seen;
        RotatingFormSubmission? succeeded;

        await tester.pumpComponent(
          RotatingForm(
            validate: (submission) {
              seen = submission;
              return validation.future;
            },
            onSuccess: (submission) {
              succeeded = submission;
              return null;
            },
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
        );

        await tester.enterText('api-svc');
        await tester.sendTab();
        await tester.sendEnter();
        await tester.pump();

        expect(seen?.formName, 'Staging');
        expect(seen?.formIndex, 0);
        expect(seen?.values['name'], 'api-svc');
        expect(
          tester.terminalState.containsText(
            'Validating submission... (Staging)',
          ),
          isTrue,
        );

        final locked = tester.terminalState.findText('Production').first;
        await tester.tap(locked.x + 1, locked.y);
        await tester.pump();
        expect(tester.terminalState.containsText('api-svc'), isTrue);

        validation.complete(
          const ValidationFailure([
            ValidationIssue(label: 'name', message: 'Reserved name'),
          ]),
        );
        await _settle(tester);
        expect(succeeded, isNull);
        expect(
          tester.terminalState.containsText('Validation issues: (Staging)'),
          isTrue,
        );

        final unlocked = tester.terminalState.findText('Production').first;
        await tester.tap(unlocked.x + 1, unlocked.y);
        await tester.pump();
        await tester.pump();
        expect(tester.terminalState.containsText('api-svc'), isFalse);
        expect(tester.terminalState.containsText('Reserved name'), isFalse);
      });
    });
  });

  group('FormReview submission status', () {
    test(
      'an opted-in live review hosts feedback before its Submit action',
      () async {
        await testNocterm('review hosted feedback', size: const Size(80, 30), (
          tester,
        ) async {
          await tester.pumpComponent(
            PaginatedForm(
              validate: (_) => const ValidationFailure([
                ValidationIssue(label: 'email', message: 'Enter an email'),
              ]),
              onSuccess: (_) => null,
              fieldSets: const [
                FieldSet(
                  name: 'Identity',
                  children: [TextInput(label: 'email')],
                ),
                FieldSet(
                  name: 'Review',
                  ownsSubmitAction: true,
                  children: [
                    FormReview(
                      showsSubmissionStatus: true,
                      submitLabel: 'Finish',
                    ),
                  ],
                ),
              ],
            ),
          );

          await tester.enterText('ada');
          await tester.sendTab();
          await tester.sendEnter(); // Next
          await tester.pump();
          await tester.sendEnter(); // Finish

          await _settle(tester);

          final state = tester.terminalState;
          final summary = state.findText('Validation issues:');
          expect(summary, hasLength(1), reason: 'shell feedback is suppressed');
          final row = state.findText('ada').first;
          final finish = state.findText('Finish').first;
          expect(summary.first.y, greaterThan(row.y));
          expect(summary.first.y, lessThan(finish.y));
          expect(state.containsText('Enter an email'), isTrue);
          expect(state.containsText('ada'), isTrue);
        });
      },
    );

    test('a second opted-in live review is a configuration error', () async {
      final errors = <Object>[];
      final previous = NoctermError.onError;
      NoctermError.onError = (details) => errors.add(details.exception);
      addTearDown(() => NoctermError.onError = previous);

      await testNocterm('duplicate review opt-in', (tester) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: const [
              TextInput(label: 'name'),
              FormReview(showsSubmissionStatus: true),
              FormReview(showsSubmissionStatus: true),
            ],
          ),
        );
      });
      expect(errors.whereType<StateError>(), isNotEmpty);
    });
  });
}
