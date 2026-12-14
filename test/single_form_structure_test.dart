import 'package:nocterm/nocterm.dart';
import 'package:test/test.dart';
import 'package:noctua/noctua.dart';

import 'test_fields.dart';

void main() {
  test('minimal single form shows a persistent F1 help affordance', () async {
    await testNocterm('single minimal help affordance', (tester) async {
      await tester.pumpComponent(
        SingleForm(
          onSuccess: (_) => null,
          children: const [TestTextField(label: 'name')],
        ),
      );

      expect(tester.terminalState.containsText('F1 help'), isTrue);
      expect(tester.terminalState.containsText('name'), isTrue);
      expect(tester.terminalState.containsText('[ Submit ]'), isTrue);
    });
  });

  test('card shell draws a rounded surface around the single form', () async {
    await testNocterm('single card shell', (tester) async {
      await tester.pumpComponent(
        SingleForm(
          title: 'Profile',
          structureTheme: SingleFormStructureTheme.cardShell,
          onSuccess: (_) => null,
          children: const [TestTextField(label: 'name')],
        ),
      );

      final state = tester.terminalState;
      expect(state.containsText('╭'), isTrue);
      expect(state.containsText('╰'), isTrue);
      expect(state.containsText('Profile'), isTrue);
      expect(state.containsText('name'), isTrue);
      expect(state.containsText('[ Submit ]'), isTrue);
    });
  });

  test('modal frame centers its title and submit action', () async {
    await testNocterm('single modal frame', (tester) async {
      await tester.pumpComponent(
        SingleForm(
          title: 'Profile',
          structureTheme: SingleFormStructureTheme.modalFrame,
          onSuccess: (_) => null,
          children: const [TestTextField(label: 'name')],
        ),
      );

      final state = tester.terminalState;
      expect(state.containsText('╔'), isTrue);
      expect(state.findText('Profile'), hasLength(1));
      final submit = state.findText('[ Submit ]').first;
      expect(submit.x, greaterThan(25));
    });
  });

  test(
    'inverse bands place the title in a top band and submit in a bottom band',
    () async {
      await testNocterm('single inverse bands', size: const Size(80, 24), (
        tester,
      ) async {
        await tester.pumpComponent(
          SingleForm(
            title: 'Profile',
            structureTheme: SingleFormStructureTheme.inverseBands,
            onSuccess: (_) => null,
            children: const [TestTextField(label: 'name')],
          ),
        );

        final state = tester.terminalState;
        expect(state.findText('Profile').first.y, 0);
        expect(state.findText('[ Submit ]').first.y, greaterThan(20));
      });
    },
  );

  test('minimal keeps submit near moderate-density body content', () async {
    await testNocterm(
      'single compact submit placement',
      size: const Size(80, 24),
      (tester) async {
        await tester.pumpComponent(
          SingleForm(
            onSuccess: (_) => null,
            children: const [
              TestTextField(label: 'first'),
              TestTextField(label: 'second'),
            ],
          ),
        );

        final second = tester.terminalState.findText('second').first;
        final submit = tester.terminalState.findText('[ Submit ]').first;
        expect(submit.y - second.y, 3);
      },
    );
  });

  test('compact width centers a narrower single form shell', () async {
    await testNocterm('single compact width', size: const Size(80, 24), (
      tester,
    ) async {
      await tester.pumpComponent(
        SingleForm(
          title: 'Profile',
          width: SingleFormWidth.compact,
          structureTheme: SingleFormStructureTheme.cardShell,
          onSuccess: (_) => null,
          children: const [TestTextField(label: 'name')],
        ),
      );

      final corner = tester.terminalState.findText('╭').first;
      expect(corner.x, greaterThan(10));
    });
  });

  test(
    'structural submit alignment is configurable and submission still works',
    () async {
      await testNocterm(
        'single aligned structural submit',
        size: const Size(80, 24),
        (tester) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            SingleForm(
              structureTheme: SingleFormStructureTheme.inverseBands,
              layout: const FormLayout(actionAlignment: MainAxisAlignment.end),
              onSuccess: (values) {
                submitted = values;
                return null;
              },
              children: const [TestTextField(label: 'name')],
            ),
          );

          final submit = tester.terminalState.findText('[ Submit ]').first;
          expect(submit.x, greaterThan(60));

          await tester.enterText('Ada');
          await tester.sendTab();
          await tester.sendEnter();
          expect(submitted, {'name': 'Ada'});
        },
      );
    },
  );
}
