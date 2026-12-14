import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

class _CallbackHarness extends StatefulComponent {
  const _CallbackHarness({required this.controller, required this.calls});

  final FormController controller;
  final List<String> calls;

  @override
  State<_CallbackHarness> createState() => _CallbackHarnessState();
}

class _CallbackHarnessState extends State<_CallbackHarness> {
  var _target = 'first';

  void retarget(String target) => setState(() => _target = target);

  @override
  Component build(BuildContext context) {
    final target = _target;
    return FormScope(
      controller: component.controller,
      child: FormAction(
        label: 'Focus $target',
        onActivated: () => component.calls.add(target),
      ),
    );
  }
}

void main() {
  test(
    'registered activation follows the latest onActivated callback',
    () async {
      await testNocterm('form action callback update', (tester) async {
        final controller = FormController();
        final calls = <String>[];
        await tester.pumpComponent(
          _CallbackHarness(controller: controller, calls: calls),
        );

        expect(controller.activateFocusedAction(), isTrue);
        expect(calls, ['first']);

        final state = tester.findState<_CallbackHarnessState>();
        state.retarget('second');
        await tester.pump();

        expect(tester.terminalState.containsText('Focus second'), isTrue);
        expect(controller.activateFocusedAction(), isTrue);
        expect(calls, ['first', 'second']);
      });
    },
  );
}
