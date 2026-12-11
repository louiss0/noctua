import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

void main() {
  test(
    'field shell leaves one terminal row between label and control',
    () async {
      await testNocterm('field shell label spacing', size: const Size(40, 8), (
        tester,
      ) async {
        await tester.pumpComponent(
          const FieldShell(label: 'token', focused: true, child: Text('abc')),
        );

        final label = tester.terminalState.findText('token').first;
        final control = tester.terminalState.findText('abc').first;
        expect(control.y - label.y, 2);
      });
    },
  );
}
