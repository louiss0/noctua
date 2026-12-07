import 'dart:async';

import 'package:nocterm/nocterm.dart' show NoctermTester, Text, testNocterm;
import 'package:test/test.dart';
import 'package:vesper/vesper.dart';

Future<void> _settleAsync(NoctermTester tester) async {
  await Future<void>.delayed(Duration.zero);
  await tester.pump();
}

void main() {
  group('SubmissionWorkflow', () {
    test(
      'keeps form mounted and shows validation issues on sync/async validation failure without calling operation',
      () async {
        await testNocterm('workflow validation failure', (tester) async {
          var operationCalled = false;
          final validationCompleter =
              Completer<ValidationResult<Map<String, Object?>>>();

          await tester.pumpComponent(
            SubmissionWorkflow<
              Map<String, Object?>,
              Map<String, Object?>,
              String
            >(
              validate: (_) => validationCompleter.future,
              operation: (_) {
                operationCalled = true;
                return 'done';
              },
              builder: (submit, formController, isBusy) => SingleForm(
                controller: formController,
                onSubmit: submit,
                children: const [TextInput(label: 'name')],
              ),
            ),
          );

          await tester.enterText('Ada');
          await tester.sendTab(); // name -> Submit
          await tester.sendEnter();
          await tester.pump();

          expect(tester.terminalState.containsText('Validating'), isTrue);
          expect(tester.terminalState.containsText('name'), isTrue);

          validationCompleter.complete(
            const ValidationFailure([
              ValidationIssue(
                label: 'name',
                message: 'Name is already taken',
                code: 'taken',
              ),
            ]),
          );
          await _settleAsync(tester);

          expect(operationCalled, isFalse);
          expect(
            tester.terminalState.containsText('Name is already taken'),
            isTrue,
          );
          expect(
            tester.terminalState.containsText('Ada'),
            isTrue,
            reason: 'answers remain intact after validation failure',
          );
        });
      },
    );

    test(
      'completes immediately with validated payload when no operation is provided',
      () async {
        await testNocterm('workflow validation-only success', (tester) async {
          await tester.pumpComponent(
            SubmissionWorkflow<Map<String, Object?>, String, String>(
              validate: (values) =>
                  ValidationSuccess('Hello, ${values['name']}'),
              successBuilder: (context, result, reset) => Text('Result: $result'),
              builder: (submit, formController, isBusy) => SingleForm(
                controller: formController,
                onSubmit: submit,
                children: const [TextInput(label: 'name')],
              ),
            ),
          );

          await tester.enterText('Ada');
          await tester.sendTab();
          await tester.sendEnter();
          await tester.pump();

          expect(tester.terminalState.containsText('Result: Hello, Ada'), isTrue);
        });
      },
    );

    test(
      'treats thrown validation exceptions as operational failures rather than field issues',
      () async {
        await testNocterm('workflow validation exception', (tester) async {
          await tester.pumpComponent(
            SubmissionWorkflow<Map<String, Object?>, String, String>(
              validate: (_) => throw StateError('Validator offline'),
              builder: (submit, formController, isBusy) => SingleForm(
                controller: formController,
                onSubmit: submit,
                children: const [TextInput(label: 'name')],
              ),
            ),
          );

          await tester.enterText('Ada');
          await tester.sendTab();
          await tester.sendEnter();
          await tester.pump();

          expect(tester.terminalState.containsText('Validator offline'), isTrue);
          expect(
            tester.terminalState.containsText('[ Retry ]'),
            isFalse,
            reason: 'validation exceptions have no validated payload to retry',
          );
          expect(tester.terminalState.containsText('Ada'), isTrue);
        });
      },
    );

    test(
      'ignores duplicate Submit activations while validating or working',
      () async {
        await testNocterm('workflow duplicate submit protection', (
          tester,
        ) async {
          var validateCalls = 0;
          var operationCalls = 0;
          final opCompleter = Completer<String>();

          await tester.pumpComponent(
            SubmissionWorkflow<Map<String, Object?>, String, String>(
              validate: (values) {
                validateCalls++;
                return ValidationSuccess('${values['name']}');
              },
              operation: (_) {
                operationCalls++;
                return opCompleter.future;
              },
              successBuilder: (context, result, reset) => Text('Saved: $result'),
              builder: (submit, formController, isBusy) => SingleForm(
                controller: formController,
                onSubmit: submit,
                children: const [TextInput(label: 'name')],
              ),
            ),
          );

          await tester.enterText('Ada');
          await tester.sendTab(); // name -> Submit
          await tester.sendEnter();
          await tester.pump();

          // Activate Submit again while working.
          await tester.sendEnter();
          await tester.pump();

          expect(validateCalls, 1);
          expect(operationCalls, 1);

          opCompleter.complete('ok');
          await _settleAsync(tester);
          expect(tester.terminalState.containsText('Saved: ok'), isTrue);
        });
      },
    );

    test(
      'supports retry with stored validated payload after operational failure',
      () async {
        await testNocterm('workflow operational retry', (tester) async {
          var validateCalls = 0;
          var opCalls = 0;
          final payloads = <String>[];

          await tester.pumpComponent(
            SubmissionWorkflow<Map<String, Object?>, String, String>(
              validate: (values) {
                validateCalls++;
                return ValidationSuccess('validated:${values['name']}');
              },
              operation: (payload) async {
                opCalls++;
                payloads.add(payload);
                if (opCalls == 1) {
                  throw Exception('Network timeout');
                }
                return 'created:$payload';
              },
              successBuilder: (context, result, reset) => Text(result),
              builder: (submit, formController, isBusy) => SingleForm(
                controller: formController,
                onSubmit: submit,
                children: const [TextInput(label: 'name')],
              ),
            ),
          );

          await tester.enterText('Ada');
          await tester.sendTab();
          await tester.sendEnter();
          await tester.pump();

          expect(tester.terminalState.containsText('Network timeout'), isTrue);
          expect(tester.terminalState.containsText('[ Retry ]'), isTrue);
          expect(tester.terminalState.containsText('Ada'), isTrue);

          // Activate Retry via mouse tap.
          final retryMatch = tester.terminalState.findText('[ Retry ]').first;
          await tester.tap(retryMatch.x + 2, retryMatch.y);
          await tester.pump();

          expect(validateCalls, 1);
          expect(opCalls, 2);
          expect(payloads, ['validated:Ada', 'validated:Ada']);
          expect(
            tester.terminalState.containsText('created:validated:Ada'),
            isTrue,
          );
        });
      },
    );

    test(
      'supports optional cancellation and ignores stale completions',
      () async {
        await testNocterm('workflow cancel and stale generation', (
          tester,
        ) async {
          var cancelHookCalls = 0;
          final firstOp = Completer<String>();
          final secondOp = Completer<String>();
          var opAttempt = 0;

          await tester.pumpComponent(
            SubmissionWorkflow<Map<String, Object?>, String, String>(
              validate: (values) => ValidationSuccess('${values['name']}'),
              operation: (_) {
                opAttempt++;
                return opAttempt == 1 ? firstOp.future : secondOp.future;
              },
              onCancel: () {
                cancelHookCalls++;
              },
              successBuilder: (context, result, reset) => Text('Done: $result'),
              builder: (submit, formController, isBusy) => SingleForm(
                controller: formController,
                onSubmit: submit,
                children: const [TextInput(label: 'name')],
              ),
            ),
          );

          await tester.enterText('First');
          await tester.sendTab(); // name -> Submit
          await tester.sendEnter();
          await tester.pump();

          expect(tester.terminalState.containsText('[ Cancel ]'), isTrue);

          // Activate Cancel via Tab -> Enter.
          await tester.sendTab(); // Submit -> Cancel
          await tester.sendEnter();
          await tester.pump();

          expect(cancelHookCalls, 1);
          expect(tester.terminalState.containsText('[ Cancel ]'), isFalse);

          // Stale completion from firstOp must be ignored.
          firstOp.complete('stale-result');
          await _settleAsync(tester);
          expect(
            tester.terminalState.containsText('Done: stale-result'),
            isFalse,
          );

          // Submit again (Cancel unregistered so focus returned to name -> Tab to Submit) and complete with secondOp.
          await tester.sendTab();
          await tester.sendEnter();
          await tester.pump();
          secondOp.complete('fresh-result');
          await _settleAsync(tester);
          expect(
            tester.terminalState.containsText('Done: fresh-result'),
            isTrue,
          );
        });
      },
    );

    test(
      'hides Cancel affordance when no onCancel hook is provided',
      () async {
        await testNocterm('workflow no cancel affordance', (tester) async {
          final completer = Completer<String>();
          await tester.pumpComponent(
            SubmissionWorkflow<Map<String, Object?>, String, String>(
              validate: (values) => ValidationSuccess('${values['name']}'),
              operation: (_) => completer.future,
              builder: (submit, formController, isBusy) => SingleForm(
                controller: formController,
                onSubmit: submit,
                children: const [TextInput(label: 'name')],
              ),
            ),
          );

          await tester.enterText('Ada');
          await tester.sendTab();
          await tester.sendEnter();
          await tester.pump();

          expect(tester.terminalState.containsText('[ Cancel ]'), isFalse);
          completer.complete('ok');
          await tester.pump();
        });
      },
    );

    test(
      'keeps unknown validation labels visible without crashing and does not write to stdout',
      () async {
        await testNocterm('unknown label & no stdout', (tester) async {
          final printed = <String>[];
          await runZoned(
            () async {
              await tester.pumpComponent(
                SubmissionWorkflow<
                  Map<String, Object?>,
                  Map<String, Object?>,
                  Map<String, Object?>
                >(
                  validate: (_) => const ValidationFailure([
                    ValidationIssue(
                      label: 'nonexistent',
                      message: 'Cross-field error',
                    ),
                  ]),
                  builder: (submit, formController, isBusy) => SingleForm(
                    controller: formController,
                    onSubmit: submit,
                    children: const [TextInput(label: 'name')],
                  ),
                ),
              );

              await tester.sendTab(); // name -> Submit
              await tester.sendEnter();
              await tester.pump();

              final state = tester.terminalState;
              expect(state.containsText('Validation issues:'), isTrue);
              expect(state.containsText('Cross-field error'), isTrue);
              expect(state.containsText('[ Focus nonexistent ]'), isFalse);
              expect(state.containsText('Operation failed:'), isFalse);
            },
            zoneSpecification: ZoneSpecification(
              print: (_, _, _, line) => printed.add(line),
            ),
          );
          expect(printed, isEmpty);
        });
      },
    );

    test(
      'default success view does not expose sensitive submission values',
      () async {
        await testNocterm('default success hides secrets', (tester) async {
          await tester.pumpComponent(
            SubmissionWorkflow<
              Map<String, Object?>,
              Map<String, Object?>,
              Map<String, Object?>
            >(
              validate: (values) => ValidationSuccess(values),
              builder: (submit, formController, isBusy) => SingleForm(
                controller: formController,
                onSubmit: submit,
                children: const [PasswordInput(label: 'password')],
              ),
            ),
          );

          await tester.enterText('super-secret-value');
          await tester.sendTab();
          await tester.sendEnter();
          await tester.pump();

          final state = tester.terminalState;
          expect(state.containsText('Submission completed.'), isTrue);
          expect(state.containsText('super-secret-value'), isFalse);
        });
      },
    );
  });

  group('SingleForm workflow integration', () {
    test(
      'focuses invalid field from summary, preserves answers, and succeeds after correction',
      () async {
        await testNocterm('single form error focus and resubmit', (
          tester,
        ) async {
          await tester.pumpComponent(
            SubmissionWorkflow<Map<String, Object?>, String, String>(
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
          );

          await tester.enterText('Ada');
          await tester.sendTab(); // name -> email
          await tester.enterText('bad');
          await tester.sendTab(); // email -> Submit
          await tester.sendEnter();
          await tester.pump();

          expect(
            tester.terminalState.containsText('Enter a valid email'),
            isTrue,
          );
          expect(tester.terminalState.containsText('[ Focus email ]'), isTrue);

          // Activate Focus email via mouse tap -> focuses email directly.
          final focusMatch =
              tester.terminalState.findText('[ Focus email ]').first;
          await tester.tap(focusMatch.x + 2, focusMatch.y);
          await tester.pump();

          // Append '@example.com' into the focused email field.
          await tester.enterText('@example.com');
          await tester.sendTab(); // email -> Submit
          await tester.sendEnter();
          await tester.pump();

          expect(
            tester.terminalState.containsText('Registered: Ada <bad@example.com>'),
            isTrue,
          );
        });
      },
    );
  });

  group('PaginatedForm workflow integration', () {
    test(
      'reveals non-active page for invalid field, preserves other pages, includes unvisited defaults, and succeeds',
      () async {
        await testNocterm('paginated workflow cross-page reveal', (
          tester,
        ) async {
          await tester.pumpComponent(
            SubmissionWorkflow<Map<String, Object?>, Map<String, Object?>, String>(
              validate: (values) {
                final email = (values['email'] as String?) ?? '';
                if (!email.contains('@')) {
                  return const ValidationFailure([
                    ValidationIssue(
                      label: 'email',
                      message: 'Email must contain @',
                    ),
                  ]);
                }
                return ValidationSuccess(values);
              },
              operation: (validated) async =>
                  '${validated['username']}|${validated['email']}|${validated['tier']}',
              successBuilder: (context, result, reset) => Text('Done: $result'),
              builder: (submit, formController, isBusy) => PaginatedForm(
                controller: formController,
                onSubmit: submit,
                pages: [
                  const FormPage(
                    title: 'Account',
                    children: [
                      TextInput(label: 'username'),
                      EmailInput(label: 'email'),
                    ],
                  ),
                  FormPage(
                    title: 'Plan',
                    children: [
                      RadioList<String>(
                        label: 'tier',
                        initialValue: 'pro',
                        options: const [
                          ChoiceOption(value: 'free', label: 'Free'),
                          ChoiceOption(value: 'pro', label: 'Pro'),
                        ],
                      ),
                    ],
                  ),
                  const FormPage(
                    title: 'Confirm',
                    children: [CheckboxField(label: 'agree', initialValue: true)],
                  ),
                ],
              ),
            ),
          );

          await tester.enterText('ada');
          await tester.sendTab(); // username -> email
          await tester.enterText('invalid');
          await tester.sendTab(); // email -> Next >
          await tester.sendEnter(); // -> page 2 (Plan)
          await tester.pump();
          // Skip editing page 2 (Plan) so unvisited default 'pro' is tested,
          // just go to page 3 via keyboard traversal.
          await tester.sendTab(); // tier -> < Back
          await tester.sendTab(); // < Back -> Next >
          await tester.sendEnter(); // -> page 3 (Confirm)
          await tester.pump();
          expect(tester.terminalState.containsText('Step 3/3: Confirm'), isTrue);

          // Submit on page 3.
          await tester.sendTab(); // agree -> < Back
          await tester.sendTab(); // < Back -> Submit
          await tester.sendEnter();
          await tester.pump();

          expect(
            tester.terminalState.containsText('Email must contain @'),
            isTrue,
          );
          expect(tester.terminalState.containsText('[ Focus email ]'), isTrue);

          // Reveal email -> jumps back to Step 1/3: Account and focuses email.
          final focusMatch =
              tester.terminalState.findText('[ Focus email ]').first;
          await tester.tap(focusMatch.x + 2, focusMatch.y);
          await tester.pump();
          expect(tester.terminalState.containsText('Step 1/3: Account'), isTrue);
          expect(tester.terminalState.containsText('ada'), isTrue);

          // Fix email and navigate to page 3 to submit.
          await tester.enterText('@example.com');
          await tester.sendTab(); // email -> Next >
          await tester.sendEnter(); // -> page 2
          await tester.pump();
          await tester.sendTab(); // tier -> < Back
          await tester.sendTab(); // < Back -> Next >
          await tester.sendEnter(); // -> page 3
          await tester.pump();
          await tester.sendTab(); // agree -> < Back
          await tester.sendTab(); // < Back -> Submit
          await tester.sendEnter();
          await _settleAsync(tester);

          expect(
            tester.terminalState.containsText(
              'Done: ada|invalid@example.com|pro',
            ),
            isTrue,
          );
        });
      },
    );
  });

  group('RotatingForm workflow integration', () {
    test(
      'locks rotation while pending, scopes validation and errors to submitted entry, and unlocks on failure',
      () async {
        await testNocterm('rotating workflow lock and scoping', (tester) async {
          final validationCompleter =
              Completer<ValidationResult<String>>();
          RotatingFormSubmission? seenSubmission;

          await tester.pumpComponent(
            SubmissionWorkflow<RotatingFormSubmission, String, String>(
              submissionLabel: (s) => s.formName,
              validate: (submission) {
                seenSubmission = submission;
                return validationCompleter.future;
              },
              successBuilder: (context, result, reset) => Text('Saved: $result'),
              builder: (submit, formController, isBusy) => RotatingForm(
                controller: formController,
                rotationEnabled: !isBusy,
                onSubmit: submit,
                entries: const [
                  RotatingFormEntry(
                    name: 'Staging',
                    children: [TextInput(label: 'name')],
                  ),
                  RotatingFormEntry(
                    name: 'Production',
                    children: [TextInput(label: 'name')],
                  ),
                ],
              ),
            ),
          );

          await tester.enterText('api-svc');
          await tester.sendTab(); // name -> Submit
          await tester.sendEnter();
          await tester.pump();

          expect(seenSubmission?.formName, 'Staging');
          expect(seenSubmission?.formIndex, 0);
          expect(seenSubmission?.values['name'], 'api-svc');
          expect(
            tester.terminalState.containsText('Validating submission... (Staging)'),
            isTrue,
          );

          // Rotation must be locked while validating (name strip & Previous/Next).
          final prodMatch = tester.terminalState.findText('Production').first;
          await tester.tap(prodMatch.x + 1, prodMatch.y);
          await tester.pump();
          expect(tester.terminalState.containsText('api-svc'), isTrue);

          final nextMatch =
              tester.terminalState.findText('[ Next form ]').first;
          await tester.tap(nextMatch.x + 2, nextMatch.y);
          await tester.pump();
          expect(tester.terminalState.containsText('api-svc'), isTrue);

          // Fail validation with an issue on the repeated label 'name'.
          validationCompleter.complete(
            const ValidationFailure([
              ValidationIssue(label: 'name', message: 'Reserved name'),
            ]),
          );
          await _settleAsync(tester);

          expect(
            tester.terminalState.containsText('Validation issues: (Staging)'),
            isTrue,
          );
          expect(tester.terminalState.containsText('Reserved name'), isTrue);
          expect(tester.terminalState.containsText('[ Focus name ]'), isTrue);

          // Rotation is unlocked again after returning to editing.
          final prodMatch2 = tester.terminalState.findText('Production').first;
          await tester.tap(prodMatch2.x + 1, prodMatch2.y);
          await tester.pump();
          await tester.pump();
          expect(tester.terminalState.containsText('> name'), isTrue);
          expect(tester.terminalState.containsText('api-svc'), isFalse);
        });
      },
    );
  });
}
