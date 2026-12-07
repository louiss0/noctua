import 'package:nocterm/nocterm.dart' show testNocterm;
import 'package:vesper/vesper.dart';
import 'package:test/test.dart';

void main() {
  group('FormController registration', () {
    test('reads live values instead of owning copies', () {
      final controller = FormController();
      var componentValue = 1;
      final token = controller.registerField('answer', () => componentValue);

      componentValue = 2;
      expect(controller.snapshot()['answer'], 2);

      controller.unregister(token);
      expect(controller.snapshot(), isEmpty);
    });

    test('rejects duplicate labels clearly at registration time', () {
      final controller = FormController();
      controller.registerField('answer', () => 1);

      expect(
        () => controller.registerField('answer', () => 2),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message.toString(),
            'message',
            contains('answer'),
          ),
        ),
      );
    });

    test('frees a label when its field unregisters', () {
      final controller = FormController();
      final token = controller.registerField('answer', () => 1);
      controller.unregister(token);

      final replacement = controller.registerField('answer', () => 2);
      expect(controller.snapshot(), {'answer': 2});
      controller.unregister(replacement);
    });

    test('snapshot preserves registration order', () {
      final controller = FormController();
      controller.registerField('zeta', () => 1);
      controller.registerField('alpha', () => 2);
      controller.registerField('mid', () => 3);

      expect(controller.snapshot().keys.toList(), ['zeta', 'alpha', 'mid']);
    });

    test('actions do not contribute answer entries', () {
      final controller = FormController();
      controller.registerField('answer', () => 1);
      controller.registerAction();

      expect(controller.snapshot(), {'answer': 1});
    });
  });

  group('FormController snapshot immutability', () {
    test('defensively copies mutable list values', () {
      final controller = FormController();
      final backing = <String>['a'];
      controller.registerField('items', () => backing);

      final snapshot = controller.snapshot();
      backing.add('b');

      expect(snapshot['items'], ['a']);
      expect(
        () => (snapshot['items']! as List).add('c'),
        throwsUnsupportedError,
      );
    });

    test('defensively copies mutable set and map values', () {
      final controller = FormController();
      final backingSet = <int>{1};
      final backingMap = <String, int>{'x': 1};
      controller.registerField('set', () => backingSet);
      controller.registerField('map', () => backingMap);

      final snapshot = controller.snapshot();
      backingSet.add(2);
      backingMap['y'] = 2;

      expect(snapshot['set'], {1});
      expect(snapshot['map'], {'x': 1});
    });

    test('emitted map cannot be mutated by the consumer', () {
      final controller = FormController();
      controller.registerField('answer', () => 1);

      final snapshot = controller.snapshot();
      expect(() => snapshot['other'] = 2, throwsUnsupportedError);
    });
  });

  group('FormController focus traversal', () {
    test('first registered participant receives initial focus', () {
      final controller = FormController();
      final first = controller.registerField('one', () => null);
      controller.registerField('two', () => null);

      expect(controller.isFocused(first), isTrue);
    });

    test('moveFocus cycles through active participants in order', () {
      final controller = FormController();
      final one = controller.registerField('one', () => null);
      final two = controller.registerField('two', () => null);
      final three = controller.registerAction();

      expect(controller.isFocused(one), isTrue);
      controller.moveFocus(1);
      expect(controller.isFocused(two), isTrue);
      controller.moveFocus(1);
      expect(controller.isFocused(three), isTrue);
      controller.moveFocus(1);
      expect(controller.isFocused(one), isTrue);
      controller.moveFocus(-1);
      expect(controller.isFocused(three), isTrue);
    });

    test('skips participants on inactive pages', () {
      final controller = FormController();
      final pageZero = controller.registerField(
        'zero',
        () => null,
        pageIndex: 0,
      );
      controller.registerField('one', () => null, pageIndex: 1);
      final action = controller.registerAction();

      expect(controller.isFocused(pageZero), isTrue);
      controller.moveFocus(1);
      // page-1 field is inactive on page 0, so focus skips to the action.
      expect(controller.isFocused(action), isTrue);
    });

    test('changing the active page focuses the first participant of it', () {
      final controller = FormController();
      controller.registerField('zero', () => null, pageIndex: 0);
      final pageOne = controller.registerField('one', () => null, pageIndex: 1);
      controller.registerAction();

      controller.setActivePage(1);
      expect(controller.activePageIndex, 1);
      expect(controller.isFocused(pageOne), isTrue);
    });

    test('pageless participants are active on every page', () {
      final controller = FormController();
      controller.registerField('zero', () => null, pageIndex: 0);
      final action = controller.registerAction();

      controller.setActivePage(1);
      controller.moveFocus(1);
      // No fields exist on page 1, so traversal falls back to the action.
      expect(controller.isFocused(action), isTrue);
    });

    test('focus leaves an unregistered participant', () {
      final controller = FormController();
      final one = controller.registerField('one', () => null);
      final two = controller.registerField('two', () => null);

      expect(controller.isFocused(one), isTrue);
      controller.unregister(one);
      expect(controller.isFocused(two), isTrue);
    });

    test('focus changes notify listeners', () {
      final controller = FormController();
      controller.registerField('one', () => null);
      controller.registerField('two', () => null);

      var notifications = 0;
      void listener() => notifications++;
      controller.addListener(listener);
      controller.moveFocus(1);
      expect(notifications, greaterThan(0));
      controller.removeListener(listener);
    });

    test('revealField focuses a registered field and ignores unknown labels', () {
      final controller = FormController();
      final nameToken = controller.registerField('name', () => 'Ada');
      final emailToken = controller.registerField('email', () => 'a@b.c');

      expect(controller.hasField('email'), isTrue);
      expect(controller.hasField('missing'), isFalse);
      expect(controller.isFocused(nameToken), isTrue);

      expect(controller.revealField('email'), isTrue);
      expect(controller.isFocused(emailToken), isTrue);

      expect(controller.revealField('missing'), isFalse);
      expect(controller.isFocused(emailToken), isTrue);
    });

    test(
      'revealField activates the target page and focuses the field in PaginatedForm',
      () async {
        await testNocterm('revealField paginated page switch', (tester) async {
          final controller = FormController();
          await tester.pumpComponent(
            PaginatedForm(
              controller: controller,
              onSubmit: (_) {},
              pages: const [
                FormPage(
                  title: 'Account',
                  children: [
                    TextInput(label: 'username'),
                    EmailInput(label: 'email'),
                  ],
                ),
                FormPage(
                  title: 'Confirm',
                  children: [CheckboxField(label: 'agree')],
                ),
              ],
            ),
          );

          // Move to page 2.
          await tester.sendTab(); // username -> email
          await tester.sendTab(); // email -> Next >
          await tester.sendEnter(); // -> page 2
          await tester.pump();
          expect(tester.terminalState.containsText('Step 2/2: Confirm'), isTrue);

          // Reveal 'email' on page 1.
          expect(controller.revealField('email'), isTrue);
          await tester.pump();
          expect(tester.terminalState.containsText('Step 1/2: Account'), isTrue);

          // Typing should go into 'email', not 'username'.
          await tester.enterText('ada@example.com');
          await tester.pump();
          expect(controller.snapshot()['email'], 'ada@example.com');
          expect(controller.snapshot()['username'], '');
        });
      },
    );
  });
}
