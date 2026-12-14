import 'package:image/image.dart' as img;
import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:noctua/themes.dart' as certified;

import 'terminal_renderer.dart';

/// One generated behavior capture ready to be encoded as a GIF.
final class BehaviorCapture {
  BehaviorCapture({
    required this.fileName,
    required this.frames,
    required this.frameDurations,
  });

  final String fileName;
  final List<img.Image> frames;
  final List<int> frameDurations;
}

/// The exact single form configuration used by the documentation capture.
SingleForm buildSingleCaptureForm() {
  return SingleForm(
    onSuccess: (values) => null,
    children: const [
      TextInput(label: 'release name', placeholder: 'aurora', width: 34),
      TextInput(
        label: 'maintainer email',
        placeholder: 'you@example.com',
        width: 34,
      ),
      CheckboxField(label: 'publish release notes'),
    ],
  );
}

/// The exact paginated form configuration used by the documentation capture.
PaginatedForm buildPaginatedCaptureForm() {
  return PaginatedForm(
    onSuccess: (values) => null,
    fieldSets: const [
      FieldSet(
        name: 'Welcome',
        children: [
          TextInput(
            label: 'display name',
            placeholder: 'Ada Lovelace',
            width: 34,
          ),
        ],
      ),
      FieldSet(
        name: 'Workspace',
        children: [
          TextInput(label: 'team name', placeholder: 'night owls', width: 34),
        ],
      ),
      FieldSet(
        name: 'Consent',
        children: [CheckboxField(label: 'share anonymous usage data')],
      ),
    ],
  );
}

/// The exact rotating form configuration used by the documentation capture.
RotatingForm buildRotatingCaptureForm() {
  return RotatingForm(
    onSuccess: (submission) => null,
    fieldSets: const [
      FieldSet(
        name: 'Profile',
        children: [
          TextInput(
            label: 'display name',
            placeholder: 'Ada Lovelace',
            width: 34,
          ),
        ],
      ),
      FieldSet(
        name: 'Notifications',
        children: [
          SwitchField(label: 'email notifications', initialValue: true),
          SwitchField(label: 'push notifications'),
        ],
      ),
      FieldSet(
        name: 'Security',
        children: [PasswordInput(label: 'current passphrase', width: 34)],
      ),
    ],
  );
}

class _Recorder {
  _Recorder(this.tester, this.theme);

  final NoctermTester tester;
  final TuiThemeData theme;
  final renderer = const TerminalRenderer();
  final frames = <img.Image>[];
  final durations = <int>[];

  Future<void> capture(int durationMilliseconds) async {
    final state = tester.terminalState;
    final crop = TerminalCrop(
      left: 0,
      top: 0,
      width: state.size.width.toInt(),
      height: state.size.height.toInt(),
    );
    frames.add(renderer.render(state, theme: theme, crop: crop));
    durations.add(durationMilliseconds);
  }
}

const _shiftTab = KeyboardEvent(
  logicalKey: LogicalKey.tab,
  modifiers: ModifierKeys(shift: true),
);

Future<void> _shiftFocusBack(NoctermTester tester, int count) async {
  for (var i = 0; i < count; i++) {
    await tester.sendKeyEvent(_shiftTab);
  }
}

Future<BehaviorCapture> captureSingleForm() async {
  final tester = await NoctermTester.create(size: const Size(80, 24));
  try {
    final recorder = _Recorder(tester, certified.tokyoNight);
    await tester.pumpComponent(
      TuiTheme(data: certified.tokyoNight, child: buildSingleCaptureForm()),
    );

    await recorder.capture(800);
    for (final character in 'Ada'.split('')) {
      await tester.enterText(character);
      await recorder.capture(130);
    }
    await recorder.capture(400);
    await tester.sendTab();
    await recorder.capture(350);
    for (final character in 'ada@x.dev'.split('')) {
      await tester.enterText(character);
      await recorder.capture(130);
    }
    await recorder.capture(450);
    await tester.sendTab();
    await recorder.capture(350);
    await tester.sendKey(LogicalKey.space);
    await recorder.capture(550);
    await tester.sendTab();
    await recorder.capture(650);
    await recorder.capture(1800);

    return BehaviorCapture(
      fileName: 'single-form-continuous-editing.gif',
      frames: recorder.frames,
      frameDurations: recorder.durations,
    );
  } finally {
    tester.dispose();
  }
}

Future<BehaviorCapture> capturePaginatedForm() async {
  final tester = await NoctermTester.create(size: const Size(80, 24));
  try {
    final recorder = _Recorder(tester, certified.rosePine);
    await tester.pumpComponent(
      TuiTheme(data: certified.rosePine, child: buildPaginatedCaptureForm()),
    );

    await recorder.capture(1000);
    for (final character in 'Ada'.split('')) {
      await tester.enterText(character);
      await recorder.capture(140);
    }
    await recorder.capture(700);
    await tester.sendTab();
    await recorder.capture(450);
    await tester.sendEnter();
    await recorder.capture(700);
    await recorder.capture(500);
    await tester.sendTab();
    await recorder.capture(450);
    await tester.sendEnter();
    await recorder.capture(2200);

    return BehaviorCapture(
      fileName: 'paginated-form-state-retention.gif',
      frames: recorder.frames,
      frameDurations: recorder.durations,
    );
  } finally {
    tester.dispose();
  }
}

Future<BehaviorCapture> captureRotatingForm() async {
  final tester = await NoctermTester.create(size: const Size(80, 24));
  try {
    final recorder = _Recorder(tester, certified.oxocarbon);
    await tester.pumpComponent(
      TuiTheme(data: certified.oxocarbon, child: buildRotatingCaptureForm()),
    );

    await recorder.capture(900);
    for (final character in 'Ada'.split('')) {
      await tester.enterText(character);
      await recorder.capture(140);
    }
    await recorder.capture(600);

    // Shift+Tab walks backward through the individually focusable form
    // names: Security, then Notifications. Enter commits Notifications.
    await _shiftFocusBack(tester, 1);
    await recorder.capture(350);
    await _shiftFocusBack(tester, 1);
    await recorder.capture(550);
    await tester.sendEnter();
    await tester.pump();
    await recorder.capture(1000);

    // From the first Notifications field, Shift+Tab walks through Security
    // and Notifications before reaching Profile. Enter commits the return.
    await _shiftFocusBack(tester, 1);
    await recorder.capture(300);
    await _shiftFocusBack(tester, 1);
    await recorder.capture(300);
    await _shiftFocusBack(tester, 1);
    await recorder.capture(450);
    await tester.sendEnter();
    await tester.pump();
    await recorder.capture(1900);

    return BehaviorCapture(
      fileName: 'rotating-form-destructive-switch.gif',
      frames: recorder.frames,
      frameDurations: recorder.durations,
    );
  } finally {
    tester.dispose();
  }
}
