import 'package:nocterm/nocterm.dart';
import 'package:test/test.dart';
import 'package:vesper/vesper.dart';

import '../example/submission_session.dart';

void main() {
  group('SubmissionSession', () {
    test(
      'renders submitted SingleForm values inside the terminal UI',
      () async {
        await testNocterm('single submission output', (tester) async {
          await tester.pumpComponent(
            SubmissionSession<Map<String, Object?>>(
              titleFor: (_) => 'Submitted values',
              valuesFor: (values) => values,
              builder: (submit) => SingleForm(
                onSubmit: submit,
                children: const [
                  TextInput(label: 'name'),
                  CheckboxField(label: 'subscribe', initialValue: true),
                ],
              ),
            ),
          );

          await tester.enterText('Ada');
          await tester.sendTab(); // name -> subscribe
          await tester.sendTab(); // subscribe -> Submit
          await tester.sendEnter();
          await tester.pump();

          final state = tester.terminalState;
          expect(state.containsText('Submitted values'), isTrue);
          expect(state.containsText('name: Ada'), isTrue);
          expect(state.containsText('subscribe: true'), isTrue);
          expect(state.containsText('[ Exit ]'), isTrue);
          expect(
            state.containsText('> name'),
            isFalse,
            reason: 'the form is replaced by its result screen',
          );
        });
      },
    );

    test('renders rotating-form submission identity and values', () async {
      await testNocterm('rotating submission output', (tester) async {
        await tester.pumpComponent(
          SubmissionSession<RotatingFormSubmission>(
            titleFor: (submission) =>
                'Submitted "${submission.formName}" (index ${submission.formIndex})',
            valuesFor: (submission) => submission.values,
            builder: (submit) => RotatingForm(
              onSubmit: submit,
              entries: const [
                RotatingFormEntry(
                  name: 'Profile',
                  children: [
                    TextInput(label: 'display name'),
                    EmailInput(label: 'email'),
                  ],
                ),
              ],
            ),
          ),
        );

        await tester.enterText('Ada');
        await tester.sendTab(); // display name -> email
        await tester.sendTab(); // email -> Submit
        await tester.sendEnter();
        await tester.pump();

        final state = tester.terminalState;
        expect(state.containsText('Submitted "Profile" (index 0)'), isTrue);
        expect(state.containsText('display name: Ada'), isTrue);
        expect(state.containsText('email: (empty)'), isTrue);
        expect(state.containsText('[ Exit ]'), isTrue);
      });
    });

    test('formats scalar and structured values for terminal display', () {
      expect(SubmissionResultScreen.valueText(null), 'null');
      expect(SubmissionResultScreen.valueText(''), '(empty)');
      expect(SubmissionResultScreen.valueText('Ada'), 'Ada');
      expect(SubmissionResultScreen.valueText(true), 'true');
      expect(SubmissionResultScreen.valueText(['a', 2]), '["a",2]');
      expect(
        SubmissionResultScreen.entryText('new passphrase', 'secret-value'),
        'new passphrase: ••••••••',
      );
      expect(
        SubmissionResultScreen.entryText('display name', 'Ada'),
        'display name: Ada',
      );
    });
  });
}
