import 'package:nocterm/nocterm.dart' hide isEmpty, isNotEmpty;
import 'package:noctua/noctua.dart';
import 'package:test/test.dart';

class ExpenseClaimApp extends StatefulComponent {
  const ExpenseClaimApp({super.key});

  @override
  State<ExpenseClaimApp> createState() => _ExpenseClaimAppState();
}

class _ExpenseClaimAppState extends State<ExpenseClaimApp> {
  final FormController _controller = FormController();
  Map<String, Object?> _liveSnapshot = const {};
  Map<String, Object?>? _submittedReceipt;

  @override
  void initState() {
    super.initState();
    _controller.addAnswerChangeListener(_handleAnswerChange);
  }

  @override
  void dispose() {
    _controller.removeAnswerChangeListener(_handleAnswerChange);
    super.dispose();
  }

  void _handleAnswerChange(FormAnswerChange _) {
    setState(() {
      _liveSnapshot = _controller.snapshot();
    });
  }

  @override
  Component build(BuildContext context) {
    final receipt = _submittedReceipt;
    if (receipt != null) {
      return FormReview.fixed(
        heading: 'Submitted claim',
        values: receipt,
        sensitiveLabels: const {'card last four'},
      );
    }

    final merchant = (_liveSnapshot['merchant'] as String?) ?? '';
    final amount = _liveSnapshot['amount'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Live preview: ${merchant.isEmpty ? '(unnamed)' : merchant} — \$${amount ?? 0}',
        ),
        const SizedBox(height: 1),
        Expanded(
          child: SingleForm(
            controller: _controller,
            submitLabel: 'Submit claim',
            onSuccess: (values) {
              setState(() {
                _submittedReceipt = values;
              });
              return null;
            },
            children: const [
              TextInput(label: 'merchant'),
              DecimalInput(label: 'amount'),
              TextInput(label: 'card last four', initialValue: '4242'),
            ],
          ),
        ),
      ],
    );
  }
}

void main() {
  test('expense claim updates live preview via FormController and renders a fixed receipt on submit', () async {
    await testNocterm('expense claim controller receipt', (tester) async {
      await tester.pumpComponent(const ExpenseClaimApp());

      expect(
        tester.terminalState.containsText('Live preview: (unnamed) — \$0'),
        isTrue,
      );

      await tester.enterText('Railways');
      await tester.pump();
      expect(
        tester.terminalState.containsText('Live preview: Railways — \$0'),
        isTrue,
      );

      await tester.sendTab();
      await tester.enterText('48.50');
      await tester.pump();
      expect(
        tester.terminalState.containsText('Live preview: Railways — \$48.5'),
        isTrue,
      );

      // Tab past card last four to Submit claim and submit.
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendEnter();
      await tester.pump();

      // Fixed receipt renders inside the running TUI with sensitive masking.
      expect(tester.terminalState.containsText('Submitted claim'), isTrue);
      expect(tester.terminalState.containsText('Railways'), isTrue);
      expect(tester.terminalState.containsText('48.5'), isTrue);
      expect(tester.terminalState.containsText('4242'), isFalse);
    }, size: const Size(80, 24));
  });
}
