import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';

import 'submission_session.dart';

/// A minimal SingleForm search bar with filters.
Future<void> main() async {
  await runApp(
    const NoctermApp(
      title: 'Search example',
      theme: TuiThemeData.dark,
      child: _Example(),
    ),
  );
}

class _Example extends StatelessComponent {
  const _Example();

  @override
  Component build(BuildContext context) {
    return SubmissionSession<Map<String, Object?>>(
      titleFor: (_) => 'Search submitted',
      valuesFor: (values) => values,
      builder: (submit) => SingleForm(
        title: 'Search',
        onSubmit: submit,
        children: const [
          SearchInput(
            label: 'query',
            placeholder: 'Search the docs…',
            width: 44,
          ),
          CheckboxField(label: 'include archived'),
          IntegerRangeField(
            label: 'results per page',
            minimum: 5,
            maximum: 50,
            initialValue: 20,
          ),
        ],
      ),
    );
  }
}
