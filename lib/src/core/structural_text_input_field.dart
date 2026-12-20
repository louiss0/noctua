import 'dart:async';

import 'package:nocterm/nocterm.dart';

import '../ascii/ascii_chrome.dart';
import 'field_shell.dart';
import 'form_controller.dart';
import 'form_field.dart';
import 'structural_input.dart';

/// Public base class for custom constrained text field components.
///
/// Subclasses define the structural alphabet/grammar through
/// [isPossibleText] and the typed-or-null answer through [parseCompleteText].
/// The base state supplies masked insertion, atomic rejection, visible
/// non-modal rejection feedback, exact visible text, and form integration.
///
/// A subclass receives the ordinary editing configuration through the base
/// constructor. This example uses [label], [initialValue], [width],
/// [placeholder], [onChanged], and [standaloneFocused]:
///
/// ```dart
/// final class SlugInput extends StructuralTextInputField<String> {
///   const SlugInput({
///     super.key,
///     required super.label,
///     super.initialValue,
///     super.width,
///     super.placeholder,
///     super.onChanged,
///     super.standaloneFocused,
///   });
///
///   @override
///   String get formatHint => 'lowercase slug';
///
///   @override
///   String get rejectionReason => 'use lowercase letters, digits, and hyphens';
///
///   @override
///   bool isPossibleText(String text) =>
///       RegExp(r'^[a-z0-9-]*$').hasMatch(text);
///
///   @override
///   String? parseCompleteText(String text) => text.isEmpty ? null : text;
/// }
///
/// const SlugInput(
///   label: 'project slug',
///   initialValue: 'api',
///   width: 20,
///   placeholder: 'my-project',
///   standaloneFocused: false,
/// )
/// ```
abstract class StructuralTextInputField<T> extends StatefulFormField {
  const StructuralTextInputField({
    super.key,
    required super.label,
    super.explanation,
    super.standaloneFocused,
    this.initialValue = '',
    this.width = 24,
    this.placeholder,
    this.onChanged,
  });

  /// Initial text seed. It must be structurally possible.
  final String initialValue;

  /// Width of the editable area in terminal cells.
  final double width;

  /// Placeholder displayed while the editor is empty.
  final String? placeholder;

  /// Called when the typed-or-null answer changes.
  final ValueChanged<T?>? onChanged;

  /// A persistent format hint rendered beneath the editor.
  String get formatHint;

  /// User-presentable reason shown when input is rejected.
  String get rejectionReason;

  /// Whether [text] is a structurally possible complete or transient value.
  bool isPossibleText(String text);

  /// Parses complete text, returning null for blank or partial input.
  T? parseCompleteText(String text);

  @override
  State<StructuralTextInputField<T>> createState() =>
      StructuralTextInputFieldState<T, StructuralTextInputField<T>>();

  /// Validates the configured initial value.
  void validateInitialValue() {
    if (!isPossibleText(initialValue)) {
      throw ArgumentError.value(
        initialValue,
        'initialValue',
        'is not structurally possible',
      );
    }
  }
}

/// State implementing the public constrained-text editing contract.
class StructuralTextInputFieldState<T, F extends StructuralTextInputField<T>>
    extends FormFieldState<F> {
  late final StructuralTextModel<T> _model = StructuralTextModel<T>(
    initialText: component.initialValue,
    isPossible: component.isPossibleText,
    parseComplete: component.parseCompleteText,
    rejectionReason: component.rejectionReason,
  );
  late final TextEditingController _controller = TextEditingController(
    text: component.initialValue,
  );
  String? _rejectionFeedback;
  Timer? _feedbackTimer;
  T? _lastEmittedValue;
  var _hasEmittedValue = false;

  /// The exact visible text. It is never silently rewritten.
  String get text => _controller.text;

  /// The typed answer, or null for blank or incomplete input.
  T? get value => _model.value;

  /// The current structural rejection feedback, or null when inactive.
  String? get rejectionFeedback => _rejectionFeedback;

  /// The reusable structural state backing this field.
  StructuralTextModel<T> get structuralModel => _model;

  @override
  Object? readValue() => value;

  @override
  String get controlKind => 'constrained text';

  @override
  FormFieldHelp get fieldHelp => composeFieldHelp(
    explanation:
        'Type text that follows the ${component.formatHint} structure. '
        'Structurally invalid input is rejected and never becomes an answer; '
        'incomplete input leaves the answer empty until it forms a complete '
        'value. The answer is the parsed typed value or null when blank or '
        'incomplete.',
    applicationExplanation: component.explanation,
    keys: const [
      FormKeyHelp(
        key: 'Text editing keys',
        description: 'Type within the constrained structure',
      ),
      FormKeyHelp(key: 'Ctrl+U', description: 'Clear the input'),
    ],
  );

  @override
  void initState() {
    super.initState();
    component.validateInitialValue();
  }

  void _showRejection(String reason) {
    _feedbackTimer?.cancel();
    setState(() => _rejectionFeedback = 'rejected: $reason');
    _feedbackTimer = Timer(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      setState(() => _rejectionFeedback = null);
    });
  }

  bool _interceptKey(KeyboardEvent event) {
    if (event.matches(LogicalKey.keyU, ctrl: true)) {
      _controller.clear();
      _model.clear();
      _emitIfChanged();
      setState(() {});
      return true;
    }
    final character = event.character;
    if (character == null || character.isEmpty) return false;
    final selection = _controller.selection;
    final candidate = _controller.text.replaceRange(
      selection.start,
      selection.end,
      character,
    );
    if (!component.isPossibleText(candidate)) {
      _showRejection(component.rejectionReason);
      return true;
    }
    return false;
  }

  void _handleChanged(String nextText) {
    if (component.isPossibleText(nextText)) {
      _model.replace(nextText);
      _emitIfChanged();
      setState(() {});
      return;
    }

    // Paste and programmatic insertion are atomic: restore the exact prior
    // visible state rather than filtering the inserted text into different input.
    final priorText = _model.text;
    _controller.text = priorText;
    _controller.selection = TextSelection.collapsed(offset: priorText.length);
    _showRejection('the whole inserted text must fit the required structure');
  }

  void _emitIfChanged() {
    final next = value;
    if (!_hasEmittedValue || next != _lastEmittedValue) {
      _hasEmittedValue = true;
      _lastEmittedValue = next;
      component.onChanged?.call(next);
    }
  }

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final ascii = AsciiChrome.maybeOf(context);
    final editor = TextField(
      controller: _controller,
      focused: isFocused,
      width: component.width,
      placeholder: component.placeholder ?? component.formatHint,
      placeholderStyle: TextStyle(color: theme.outline),
      style: TextStyle(color: theme.onSurface),
      cursorColor: theme.primary,
      selectionColor: theme.selectionColor,
      onKeyEvent: _interceptKey,
      onChanged: _handleChanged,
    );
    final body = ascii == null
        ? editor
        : ascii.controlFrame(
            focused: isFocused,
            child: SizedBox(width: component.width, child: editor),
          );
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          body,
          Text(
            'format: ${component.formatHint}',
            style: TextStyle(color: theme.outline),
          ),
          if (_rejectionFeedback != null)
            Text(_rejectionFeedback!, style: TextStyle(color: theme.error)),
        ],
      ),
    );
  }
}
