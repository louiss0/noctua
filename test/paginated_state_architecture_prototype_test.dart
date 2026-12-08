import 'package:nocterm/nocterm.dart';
import 'package:test/test.dart';

import '../example/paginated_state_architecture_prototype.dart';

void main() {
  test('registry reads current component values instead of owning copies', () {
    final registry = FormRegistry();
    var componentValue = 1;
    final token = registry.register('answer', () => componentValue);

    componentValue = 2;
    expect(registry.snapshot(), {'answer': 2});

    registry.unregister(token);
    expect(registry.snapshot(), <String, Object?>{});
  });

  test('registry rejects duplicate labels instead of overwriting them', () {
    final registry = FormRegistry();
    final token = registry.register('answer', () => 1);

    expect(() => registry.register('answer', () => 2), throwsArgumentError);

    registry.unregister(token);
    final replacement = registry.register('answer', () => 2);
    expect(registry.snapshot(), {'answer': 2});
    registry.unregister(replacement);
  });

  test(
    'paginated architecture renders the form, standalone field, and live map',
    () async {
      await testNocterm('architecture render', size: const Size(110, 28), (
        tester,
      ) async {
        await tester.pumpComponent(const PaginatedStateArchitecturePrototype());

        expect(
          tester.terminalState.containsText(
            'STATE-OWNED PAGINATED FORM PROTOTYPE',
          ),
          isTrue,
        );
        expect(tester.terminalState.containsText('Step 1/3: Identity'), isTrue);
        expect(
          tester.terminalState.containsText('Standalone component'),
          isTrue,
        );
        expect(tester.terminalState.containsText('Live form map'), isTrue);

        // Inactive field sets are mounted immediately so their labels already have
        // field sets in the aggregate map, even before the user visits those field sets.
        expect(tester.terminalState.containsText('fullName = ""'), isTrue);
        expect(tester.terminalState.containsText('email = ""'), isTrue);
        expect(tester.terminalState.containsText('role = null'), isTrue);
        expect(
          tester.terminalState.containsText('notifications = true'),
          isTrue,
        );
      });
    },
  );

  test(
    'inactive field sets preserve component-owned state across pagination',
    () async {
      await testNocterm('state retention', size: const Size(110, 28), (
        tester,
      ) async {
        await tester.pumpComponent(const PaginatedStateArchitecturePrototype());

        await tester.enterText('Ada');
        await tester.pump();
        expect(tester.terminalState.containsText('fullName = "Ada"'), isTrue);
        expect(tester.terminalState.containsText('email = ""'), isTrue);

        // fullName -> age -> Next. The first Tab proves that focus traversal
        // skips email because its inactive field set cannot receive focus.
        await tester.sendTab();
        expect(tester.terminalState.containsText('> age'), isTrue);
        await tester.sendTab();
        await tester.sendEnter();
        await tester.pump();
        expect(tester.terminalState.containsText('Step 2/3: Contact'), isTrue);

        await tester.enterText('ada@example.com');
        await tester.pump();
        expect(
          tester.terminalState.containsText('email = "ada@example.com"'),
          isTrue,
        );

        // email -> marketingOptIn -> Previous.
        await tester.sendTab();
        await tester.sendTab();
        await tester.sendEnter();
        await tester.pump();

        expect(tester.terminalState.containsText('Step 1/3: Identity'), isTrue);
        expect(tester.terminalState.containsText('Ada'), isTrue);
        expect(tester.terminalState.containsText('fullName = "Ada"'), isTrue);
        expect(
          tester.terminalState.containsText('email = "ada@example.com"'),
          isTrue,
        );
      });
    },
  );

  test('choice, checkbox, and submit produce a label-keyed snapshot', () async {
    await testNocterm('submission snapshot', size: const Size(110, 28), (
      tester,
    ) async {
      await tester.pumpComponent(const PaginatedStateArchitecturePrototype());

      // Move from field set 1 to field set 2.
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendEnter();
      await tester.pump();

      // Toggle marketing on, then move from field set 2 to field set 3.
      await tester.sendTab();
      await tester.sendKey(LogicalKey.space);
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendEnter();
      await tester.pump();
      expect(
        tester.terminalState.containsText('Step 3/3: Preferences'),
        isTrue,
      );

      // The focused role choice starts on dev; Space selects it.
      await tester.sendKey(LogicalKey.space);
      await tester.pump();
      expect(tester.terminalState.containsText('role = "dev"'), isTrue);

      // role -> notifications -> notes -> Previous -> Submit.
      for (var i = 0; i < 4; i++) {
        await tester.sendTab();
      }
      await tester.sendEnter();
      await tester.pump();

      expect(tester.terminalState.containsText('Submitted snapshot'), isTrue);
      expect(tester.terminalState.containsText('role = "dev"'), isTrue);
      expect(
        tester.terminalState.containsText('marketingOptIn = true'),
        isTrue,
      );
    });
  });
}
