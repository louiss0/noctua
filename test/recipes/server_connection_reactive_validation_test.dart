import 'package:nocterm/nocterm.dart' hide isEmpty, isNotEmpty;
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

ValidationResult validateServerConnection(Map<String, Object?> values) {
  final issues = <ValidationIssue>[];
  final host = ((values['host'] as String?) ?? '').trim();
  final port = values['port'] as int?;
  final token = (values['token'] as String?) ?? '';

  if (host.isEmpty) {
    issues.add(
      const ValidationIssue(label: 'host', message: 'Host is required.'),
    );
  }
  if (port == null || port < 1 || port > 65535) {
    issues.add(
      const ValidationIssue(
        label: 'port',
        message: 'Port must be between 1 and 65535.',
      ),
    );
  }
  if (token.length < 6) {
    issues.add(
      const ValidationIssue(
        label: 'token',
        message: 'Token must be at least 6 characters.',
      ),
    );
  }

  return issues.isEmpty ? const ValidationSuccess() : ValidationFailure(issues);
}

void main() {
  test('server connection form shows reactive validation feedback and submits once valid', () async {
    await testNocterm('server connection reactive validation', (tester) async {
      Map<String, Object?>? saved;

      await tester.pumpComponent(
        SingleForm(
          title: 'Server connection',
          submitLabel: 'Connect',
          validate: validateServerConnection,
          feedbackValidator: validateServerConnection,
          onSuccess: (values) {
            saved = values;
            return 'Connected to ${values['host']}:${values['port']}';
          },
          children: const [
            TextInput(label: 'host', placeholder: 'db.internal'),
            IntegerInput(label: 'port', initialValue: '5432'),
            PasswordInput(label: 'token'),
            CheckboxField(label: 'use tls', initialValue: true),
          ],
        ),
      );

      // Tab past all four fields to Connect and submit invalid values.
      for (var i = 0; i < 4; i++) {
        await tester.sendTab();
      }
      await tester.sendEnter();
      await tester.pump();

      expect(saved, isNull);
      expect(tester.terminalState.containsText('Host is required.'), isTrue);
      expect(
        tester.terminalState.containsText(
          'Token must be at least 6 characters.',
        ),
        isTrue,
      );

      // Tab to the first issue focus action and jump straight to `host`.
      await tester.sendTab();
      await tester.sendEnter();
      await tester.pump();

      await tester.enterText('db.internal');
      await tester.pump();

      // Reactive validation clears the host issue while keeping token open.
      expect(tester.terminalState.containsText('Host is required.'), isFalse);
      expect(
        tester.terminalState.containsText(
          'Token must be at least 6 characters.',
        ),
        isTrue,
      );
      expect(saved, isNull);

      // Move to `token` (past `port`) and enter a valid secret.
      await tester.sendTab();
      await tester.sendTab();
      await tester.enterText('secret-key');
      await tester.pump();

      expect(
        tester.terminalState.containsText(
          'Token must be at least 6 characters.',
        ),
        isFalse,
      );
      expect(saved, isNull);

      // Move past `use tls` to Connect and submit.
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendEnter();
      await tester.pump();

      expect(saved, isNotNull);
      expect(saved!['host'], 'db.internal');
      expect(saved!['port'], 5432);
      expect(saved!['token'], 'secret-key');
      expect(saved!['use tls'], isTrue);
      expect(
        tester.terminalState.containsText('Connected to db.internal:5432'),
        isTrue,
      );
    }, size: const Size(90, 34));
  });
}
