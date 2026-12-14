import 'dart:async';

import 'package:nocterm/nocterm.dart';
import 'package:test/test.dart';
import 'package:noctua/noctua.dart';

Future<void> settle(NoctermTester tester) async {
  await Future<void>.delayed(Duration.zero);
  await tester.pump();
}

SingleForm buildWorkflow({
  required FutureOr<ValidationResult> Function(Map<String, Object?>) validate,
  FutureOr<String?> Function(Map<String, Object?>)? operation,
}) {
  return SingleForm(
    validate: validate,
    onSuccess: operation ?? (_) => 'done',
    children: const [TextInput(label: 'name')],
  );
}

void main() {
  test('validation does not run for edits before the first submit', () async {
    await testNocterm('no pre-submit validation', (tester) async {
      var validateCalls = 0;
      await tester.pumpComponent(
        buildWorkflow(
          validate: (values) {
            validateCalls++;
            return const ValidationFailure([
              ValidationIssue(label: 'name', message: 'invalid'),
            ]);
          },
        ),
      );

      await tester.enterText('Ada');
      await tester.pump();
      expect(validateCalls, 0);
    });
  });

  test(
    'correcting a failed answer clears feedback without running the operation',
    () async {
      await testNocterm('reactive validation clears', (tester) async {
        var validateCalls = 0;
        var operationCalls = 0;
        await tester.pumpComponent(
          buildWorkflow(
            validate: (values) {
              validateCalls++;
              final name = values['name'] as String? ?? '';
              if (name.isEmpty) {
                return const ValidationFailure([
                  ValidationIssue(label: 'name', message: 'Name is required'),
                ]);
              }
              return const ValidationSuccess();
            },
            operation: (values) {
              operationCalls++;
              return 'done';
            },
          ),
        );

        await tester.sendTab();
        await tester.sendEnter();
        await tester.pump();
        expect(validateCalls, 1);
        expect(tester.terminalState.containsText('Name is required'), isTrue);

        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.tab,
            modifiers: ModifierKeys(shift: true),
          ),
        );
        await tester.enterText('Ada');
        await settle(tester);

        expect(validateCalls, greaterThan(1));
        expect(operationCalls, 0);
        expect(tester.terminalState.containsText('Name is required'), isFalse);
        final feedbackValidationCalls = validateCalls;

        await tester.sendTab();
        await tester.sendEnter();
        await settle(tester);
        expect(validateCalls, feedbackValidationCalls + 1);
        expect(operationCalls, 1);
      });
    },
  );

  test(
    'unrelated still-invalid issues remain while corrected issues clear',
    () async {
      await testNocterm('partial reactive correction', (tester) async {
        await tester.pumpComponent(
          SingleForm(
            validate: (values) {
              final issues = <ValidationIssue>[
                if ((values['first'] as String? ?? '').isEmpty)
                  const ValidationIssue(
                    label: 'first',
                    message: 'first required',
                  ),
                if ((values['second'] as String? ?? '').isEmpty)
                  const ValidationIssue(
                    label: 'second',
                    message: 'second required',
                  ),
              ];
              return issues.isEmpty
                  ? const ValidationSuccess()
                  : ValidationFailure(issues);
            },
            onSuccess: (_) => 'done',
            children: const [
              TextInput(label: 'first'),
              TextInput(label: 'second'),
            ],
          ),
        );

        await tester.sendTab();
        await tester.sendTab();
        await tester.sendEnter();
        await tester.pump();
        expect(tester.terminalState.containsText('first required'), isTrue);
        expect(tester.terminalState.containsText('second required'), isTrue);

        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.tab,
            modifiers: ModifierKeys(shift: true),
          ),
        );
        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.tab,
            modifiers: ModifierKeys(shift: true),
          ),
        );
        await tester.enterText('Ada');
        await settle(tester);

        expect(tester.terminalState.containsText('first required'), isFalse);
        expect(tester.terminalState.containsText('second required'), isTrue);
      });
    },
  );

  test('stale asynchronous feedback cannot overwrite newer answers', () async {
    await testNocterm('generation guarded feedback', (tester) async {
      final validations = <Completer<ValidationResult>>[];
      await tester.pumpComponent(
        buildWorkflow(
          validate: (values) {
            final completer = Completer<ValidationResult>();
            validations.add(completer);
            return completer.future;
          },
        ),
      );

      await tester.sendTab();
      await tester.sendEnter();
      await tester.pump();
      validations[0].complete(
        const ValidationFailure([
          ValidationIssue(label: 'name', message: 'invalid'),
        ]),
      );
      await settle(tester);

      await tester.sendKeyEvent(
        const KeyboardEvent(
          logicalKey: LogicalKey.tab,
          modifiers: ModifierKeys(shift: true),
        ),
      );
      await tester.enterText('A');
      await tester.pump();
      expect(validations, hasLength(2));
      await tester.enterText('B');
      await tester.pump();

      validations[1].complete(
        const ValidationFailure([
          ValidationIssue(label: 'name', message: 'stale invalid'),
        ]),
      );
      await settle(tester);
      expect(tester.terminalState.containsText('stale invalid'), isFalse);

      expect(validations, hasLength(3));
      validations[2].complete(const ValidationSuccess());
      await settle(tester);
      expect(tester.terminalState.containsText('invalid'), isFalse);
    });
  });

  test('edits after operation failure invalidate stored retry', () async {
    await testNocterm('retry invalidation', (tester) async {
      await tester.pumpComponent(
        buildWorkflow(
          validate: (values) => const ValidationSuccess(),
          operation: (_) => throw StateError('offline'),
        ),
      );

      await tester.enterText('Ada');
      await tester.sendTab();
      await tester.sendEnter();
      await settle(tester);
      expect(tester.terminalState.containsText('[ Retry ]'), isTrue);

      await tester.sendKeyEvent(
        const KeyboardEvent(
          logicalKey: LogicalKey.tab,
          modifiers: ModifierKeys(shift: true),
        ),
      );
      await tester.enterText('x');
      await settle(tester);
      expect(tester.terminalState.containsText('[ Retry ]'), isFalse);
    });
  });

  test(
    'a destructive rotating field set switch clears field set-scoped feedback',
    () async {
      await testNocterm('rotating feedback abandonment', (tester) async {
        await tester.pumpComponent(
          RotatingForm(
            validate: (submission) {
              final name = submission.values['name'] as String? ?? '';
              if (name.isEmpty) {
                return const ValidationFailure([
                  ValidationIssue(
                    label: 'name',
                    message: 'field set name required',
                  ),
                ]);
              }
              return const ValidationSuccess();
            },
            onSuccess: (_) => 'done',
            fieldSets: const [
              FieldSet(
                name: 'First',
                children: [TextInput(label: 'name')],
              ),
              FieldSet(
                name: 'Second',
                children: [TextInput(label: 'name')],
              ),
            ],
          ),
        );

        // Focus starts on the first field. Move to Submit and submit an empty answer.
        await tester.sendTab();
        await tester.sendEnter();
        await settle(tester);
        expect(
          tester.terminalState.containsText('field set name required'),
          isTrue,
        );

        final second = tester.terminalState.findText('[ Second ]').first;
        await tester.tap(second.x + 2, second.y);
        await settle(tester);

        expect(tester.terminalState.containsText(' Second '), isTrue);
        expect(
          tester.terminalState.containsText('field set name required'),
          isFalse,
        );
      });
    },
  );

  test(
    'cross-field feedback updates when either related answer changes',
    () async {
      await testNocterm('cross field reactive validation', (tester) async {
        await tester.pumpComponent(
          SingleForm(
            validate: (values) {
              final password = values['password'] as String? ?? '';
              final confirm = values['confirm'] as String? ?? '';
              if (password != confirm) {
                return const ValidationFailure([
                  ValidationIssue(
                    label: 'confirm',
                    message: 'passwords differ',
                  ),
                ]);
              }
              return const ValidationSuccess();
            },
            onSuccess: (_) => 'done',
            children: const [
              TextInput(label: 'password'),
              TextInput(label: 'confirm'),
            ],
          ),
        );

        await tester.enterText('secret');
        await tester.sendTab();
        await tester.sendTab();
        await tester.sendEnter();
        await settle(tester);
        expect(tester.terminalState.containsText('passwords differ'), isTrue);

        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.tab,
            modifiers: ModifierKeys(shift: true),
          ),
        );
        await tester.enterText('secret');
        await settle(tester);
        expect(tester.terminalState.containsText('passwords differ'), isFalse);
      });
    },
  );

  test(
    'edits made during submit validation are reconciled when failure arrives',
    () async {
      await testNocterm('in-flight edit reconciliation', (tester) async {
        final firstValidation = Completer<ValidationResult>();
        var validateCalls = 0;
        await tester.pumpComponent(
          buildWorkflow(
            validate: (values) {
              validateCalls++;
              if (validateCalls == 1) {
                return firstValidation.future;
              }
              final name = values['name'] as String? ?? '';
              return name.isEmpty
                  ? const ValidationFailure([
                      ValidationIssue(
                        label: 'name',
                        message: 'Name is required',
                      ),
                    ])
                  : const ValidationSuccess();
            },
          ),
        );

        await tester.sendTab();
        await tester.sendEnter();
        await tester.pump();
        expect(validateCalls, 1);

        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.tab,
            modifiers: ModifierKeys(shift: true),
          ),
        );
        await tester.enterText('Ada');
        await tester.pump();

        firstValidation.complete(
          const ValidationFailure([
            ValidationIssue(label: 'name', message: 'Name is required'),
          ]),
        );
        await settle(tester);
        await settle(tester);

        expect(validateCalls, 2);
        expect(tester.terminalState.containsText('Name is required'), isFalse);
      });
    },
  );

  test(
    'feedback validation exceptions are operational rather than field errors',
    () async {
      await testNocterm('feedback operational failure', (tester) async {
        var validateCalls = 0;
        await tester.pumpComponent(
          buildWorkflow(
            validate: (values) {
              validateCalls++;
              if (validateCalls == 1) {
                return const ValidationFailure([
                  ValidationIssue(label: 'name', message: 'invalid'),
                ]);
              }
              throw StateError('feedback service offline');
            },
          ),
        );

        await tester.sendTab();
        await tester.sendEnter();
        await settle(tester);
        expect(tester.terminalState.containsText('invalid'), isTrue);

        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.tab,
            modifiers: ModifierKeys(shift: true),
          ),
        );
        await tester.enterText('Ada');
        await settle(tester);

        expect(validateCalls, greaterThan(1));
        expect(tester.terminalState.containsText('Operation failed:'), isTrue);
        expect(
          tester.terminalState.containsText('feedback service offline'),
          isTrue,
        );
        expect(tester.terminalState.containsText('Retry'), isFalse);
      });
    },
  );

  test(
    'an optional feedback validator is used only for correction feedback',
    () async {
      await testNocterm('separate feedback validator', (tester) async {
        var authoritativeCalls = 0;
        var feedbackCalls = 0;
        await tester.pumpComponent(
          SingleForm(
            validate: (values) {
              authoritativeCalls++;
              return const ValidationFailure([
                ValidationIssue(label: 'name', message: 'invalid'),
              ]);
            },
            feedbackValidator: (values) {
              feedbackCalls++;
              return const ValidationSuccess();
            },
            onSuccess: (_) => 'done',
            children: const [TextInput(label: 'name')],
          ),
        );

        await tester.sendTab();
        await tester.sendEnter();
        await settle(tester);
        expect(authoritativeCalls, 1);
        expect(feedbackCalls, 0);

        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.tab,
            modifiers: ModifierKeys(shift: true),
          ),
        );
        await tester.enterText('A');
        await settle(tester);
        expect(feedbackCalls, greaterThan(0));
        expect(authoritativeCalls, 1);
      });
    },
  );

  test('feedback validation resumes after a corrected answer becomes invalid again', () async {
    await testNocterm('feedback session remains active', (tester) async {
      var validateCalls = 0;
      await tester.pumpComponent(
        buildWorkflow(
          validate: (values) {
            validateCalls++;
            final name = values['name'] as String? ?? '';
            return name.isEmpty
                ? const ValidationFailure([
                    ValidationIssue(label: 'name', message: 'Name is required'),
                  ])
                : const ValidationSuccess();
          },
        ),
      );

      await tester.sendTab();
      await tester.sendEnter();
      await settle(tester);
      expect(tester.terminalState.containsText('Name is required'), isTrue);
      expect(validateCalls, 1);

      await tester.sendKeyEvent(
        const KeyboardEvent(
          logicalKey: LogicalKey.tab,
          modifiers: ModifierKeys(shift: true),
        ),
      );
      await tester.enterText('Ada');
      await settle(tester);
      expect(tester.terminalState.containsText('Name is required'), isFalse);
      expect(validateCalls, greaterThan(1));
      final feedbackValidationCalls = validateCalls;

      await tester.sendKeyEvent(
        const KeyboardEvent(
          logicalKey: LogicalKey.keyA,
          modifiers: ModifierKeys(ctrl: true),
        ),
      );
      await tester.sendBackspace();
      await settle(tester);

      expect(validateCalls, feedbackValidationCalls + 1);
      expect(tester.terminalState.containsText('Name is required'), isTrue);
    });
  });
}
