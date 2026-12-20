import 'package:nocterm/nocterm.dart';

import 'form_controller.dart';
import 'form_overflow.dart';
import 'form_scope.dart';

/// Base contract for a state-owning form field component.
///
/// Every field component owns its editing state and current answer state,
/// has a required [label] used as its key in form emissions, and can be
/// mounted and used on its own without a form. Subclasses expose their
/// current value through [FormFieldState.readValue]; the form reads it live
/// at submission time and never takes ownership of it.
///
/// Custom fields pass the base [label] and [standaloneFocused] parameters to
/// the superclass:
///
/// ```dart
/// final class MoodField extends StatefulFormField {
///   const MoodField({
///     super.key,
///     required super.label,
///     super.standaloneFocused,
///   });
///
///   @override
///   State<MoodField> createState() => MoodFieldState();
/// }
/// ```
abstract class StatefulFormField extends StatefulComponent {
  const StatefulFormField({
    super.key,
    required this.label,
    this.standaloneFocused = true,
    this.explanation,
  });

  /// The unique label under which this field's value appears in emissions.
  final String label;

  /// Whether the field is keyboard-focused when used outside any form.
  ///
  /// Inside a form the controller decides focus and this is ignored.
  final bool standaloneFocused;

  /// Concise application-specific meaning for this field instance.
  ///
  /// When generated help opens, the trimmed explanation is composed after
  /// the component's built-in explanation as one prose block. Surrounding
  /// whitespace is trimmed and a blank explanation is treated as absent.
  /// The text never controls generated-help structure, styling, or layout.
  final String? explanation;
}

/// Composes a field's generated-help content from its built-in explanation
/// and the optional constructor-supplied [explanation].
///
/// Built-in component behavior and component-known restrictions come first;
/// the trimmed application explanation follows when nonblank. Blank results
/// are treated as absent so the help surface omits empty slots.
FormFieldHelp composeFieldHelp({
  required String explanation,
  String? applicationExplanation,
  List<FormKeyHelp> keys = const <FormKeyHelp>[],
}) {
  final builtIn = explanation.trim();
  final application = applicationExplanation?.trim() ?? '';
  final parts = [
    if (builtIn.isNotEmpty) builtIn,
    if (application.isNotEmpty) application,
  ];
  return FormFieldHelp(
    explanation: parts.join(' '),
    keys: List.unmodifiable(keys),
  );
}

/// Validates that direct field children have unique submission labels.
///
/// Forms call this before mounting their child subtree so duplicate-label
/// configuration failures surface synchronously instead of being swallowed
/// as a nested framework build error.
void validateUniqueFormFieldLabels(Iterable<Component> children) {
  final labels = <String>{};
  for (final child in children) {
    if (child is StatefulFormField && !labels.add(child.label)) {
      throw ArgumentError.value(
        child.label,
        'label',
        'Duplicate form field label: "${child.label}" is already registered',
      );
    }
  }
}

/// State base class implementing the form registration contract.
///
/// Handles registration with the nearest form when one exists,
/// controller-managed focus participation, field set awareness for paginated
/// forms, and standalone operation when no form exists. Subclasses
/// implement [readValue] to expose their current answer and use [isFocused]
/// to drive their local [Focusable] and rendering.
abstract class FormFieldState<T extends StatefulFormField> extends State<T> {
  FormController? _controller;
  int? _token;
  int? _fieldSetIndex;
  final _overflowRegistration = FormOverflowParticipantRegistration();

  /// Exposes the current answer value for form aggregation.
  ///
  /// Called by the form at submission time; the field remains the sole
  /// owner of the underlying state.
  Object? readValue();

  var _answerBaselineInitialized = false;
  Object? _answerBaseline;

  /// The control/display kind exposed through form introspection.
  ///
  /// Custom fields may override this with stable domain terminology. The
  /// fallback is the component type name, which is still more useful than a
  /// blank kind in generated help.
  String get controlKind => component.runtimeType.toString();

  /// Whether review surfaces should mask this field's answer by default.
  ///
  /// Masking is display-only and never changes the submitted answer.
  bool get sensitive => false;

  /// Component-owned generated-help content for this field.
  ///
  /// Catalog components override this with built-in behavior, restrictions,
  /// and keys, composing any constructor-supplied
  /// [StatefulFormField.explanation] after the built-in explanation. Custom
  /// fields that do not override it receive a safe fallback generated from
  /// the registered label and [controlKind].
  ///
  /// The getter may read live editing state (for example to put
  /// current-state keys first); generated help captures one snapshot when it
  /// opens.
  FormFieldHelp get fieldHelp {
    final label = component.label;
    final kind = controlKind;
    final fallback = label == kind
        ? 'A $kind form field. Its answer is read when the form is submitted.'
        : 'A $kind form field labeled "$label". Its answer is read when '
              'the form is submitted.';
    return composeFieldHelp(
      explanation: fallback,
      applicationExplanation: component.explanation,
    );
  }

  /// Whether this field currently owns a temporary modal input surface.
  ///
  /// When true, form-level navigation chords do not intercept keys before
  /// the focused field. Ordinary traversal resumes as soon as the surface
  /// closes and this returns false.
  bool get capturesInput => false;

  /// Optional field-specific display formatter used by review surfaces.
  ///
  /// Return null to use the shared fallback formatter. Formatting is
  /// display-only and must not mutate or replace the answer.
  String? formatValue(Object? value) => null;

  /// Emits a semantic answer-change notification to the enclosing form.
  ///
  /// Catalog and custom fields normally do not need to call this directly:
  /// [setState] compares the answer before and after state mutations. This
  /// hook is available for advanced fields that mutate answers through a
  /// mechanism outside `setState` while still owning their state.
  void notifyAnswerChanged() {
    _captureAnswerBaseline();
    final controller = _controller;
    final token = _token;
    if (controller != null && token != null) {
      controller.notifyAnswerChanged(token);
    }
  }

  void _primeAnswerBaseline() {
    if (!_answerBaselineInitialized) {
      _captureAnswerBaseline();
    }
  }

  void _captureAnswerBaseline() {
    _answerBaseline = _copyAnswerValue(readValue());
    _answerBaselineInitialized = true;
  }

  @override
  void setState(void Function() fn) {
    if (!_answerBaselineInitialized) {
      super.setState(fn);
      _primeAnswerBaseline();
      return;
    }
    final before = _answerBaseline;
    super.setState(fn);
    final after = _copyAnswerValue(readValue());
    if (!_answerValuesEqual(before, after)) {
      _answerBaseline = after;
      final controller = _controller;
      final token = _token;
      if (controller != null && token != null) {
        controller.notifyAnswerChanged(token);
      }
    }
  }

  /// Whether this field currently holds keyboard focus.
  ///
  /// Inside a form the controller decides; standalone fields fall back to
  /// [StatefulFormField.standaloneFocused].
  bool get isFocused {
    final controller = _controller;
    final token = _token;
    if (controller == null || token == null) {
      return component.standaloneFocused;
    }
    return controller.isFocused(token);
  }

  /// The controller of the enclosing form, or null when standalone.
  FormController? get formController => _controller;

  /// The index of the paginated field set this field belongs to, or null when
  /// the field is not inside a paginated field set.
  int? get fieldSetIndex => _fieldSetIndex;

  // `mounted` stays true while the element is inactive (deactivated but
  // not yet unmounted); controller notifications can arrive in that
  // window, so setState must be gated on the element lifecycle instead.
  var _elementActive = true;

  @override
  void activate() {
    super.activate();
    _elementActive = true;
  }

  @override
  void deactivate() {
    _elementActive = false;
    super.deactivate();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = FormScope.maybeOf(context);
    final fieldSetIndex = FieldSetScope.maybeOf(context)?.index;
    if (controller == _controller && fieldSetIndex == _fieldSetIndex) {
      return;
    }
    _unregister();
    _controller = controller;
    _fieldSetIndex = fieldSetIndex;
    if (controller != null) {
      _token = controller.registerField(
        component.label,
        readValue,
        fieldSetIndex: fieldSetIndex,
        controlKind: () => controlKind,
        sensitive: () => sensitive,
        fieldHelp: () => fieldHelp,
        valueFormatter: formatValue,
        capturesInput: () => capturesInput,
      );
      _primeAnswerBaseline();
      controller.addListener(_handleControllerChange);
    }
    _syncOverflowRegistration();
  }

  @override
  void dispose() {
    _unregister();
    super.dispose();
  }

  void _unregister() {
    _overflowRegistration.unregister();
    final controller = _controller;
    final token = _token;
    if (controller != null && token != null) {
      controller.removeListener(_handleControllerChange);
      controller.unregister(token);
    }
    _controller = null;
    _token = null;
  }

  void _syncOverflowRegistration() {
    _overflowRegistration.sync(
      context: context,
      token: _token,
      elementActive: () => _elementActive,
      focused: () => isFocused,
    );
  }

  bool? _renderedFocus;

  // Fields render only their own focus from the controller, so unrelated
  // registrations (for example actions mounted deeper in the tree during a
  // build) must not dirty them.
  void _handleControllerChange() {
    if (mounted && _elementActive) {
      final focused = isFocused;
      if (focused != _renderedFocus) {
        _renderedFocus = focused;
        setState(() {});
      }
      final token = _token;
      if (token != null && focused) {
        _overflowRegistration.reveal();
      }
    }
  }
}

Object? _copyAnswerValue(Object? value) {
  if (value is List) {
    return [for (final item in value) _copyAnswerValue(item)];
  }
  if (value is Set) {
    return {for (final item in value) _copyAnswerValue(item)};
  }
  if (value is Map) {
    return {
      for (final entry in value.entries)
        _copyAnswerValue(entry.key): _copyAnswerValue(entry.value),
    };
  }
  return value;
}

bool _answerValuesEqual(Object? a, Object? b) {
  if (identical(a, b) && a is! List && a is! Set && a is! Map) {
    return true;
  }
  if (a is List && b is List) {
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (!_answerValuesEqual(a[i], b[i])) {
        return false;
      }
    }
    return true;
  }
  if (a is Set && b is Set) {
    if (a.length != b.length) {
      return false;
    }
    for (final item in a) {
      if (!b.any((other) => _answerValuesEqual(item, other))) {
        return false;
      }
    }
    return true;
  }
  if (a is Map && b is Map) {
    if (a.length != b.length) {
      return false;
    }
    for (final entry in a.entries) {
      var found = false;
      for (final other in b.entries) {
        if (_answerValuesEqual(entry.key, other.key) &&
            _answerValuesEqual(entry.value, other.value)) {
          found = true;
          break;
        }
      }
      if (!found) {
        return false;
      }
    }
    return true;
  }
  return a == b;
}
