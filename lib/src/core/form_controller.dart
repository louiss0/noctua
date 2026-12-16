import 'package:nocterm/nocterm.dart' show Listenable;

/// Control-specific keyboard help supplied by a field component.
///
/// ```dart
/// const FormKeyHelp(
///   key: 'Ctrl+U',
///   description: 'Clear the current answer',
/// )
/// ```
final class FormKeyHelp {
  const FormKeyHelp({required this.key, required this.description});

  /// The key or chord described, such as `Enter` or `Ctrl+U`.
  final String key;

  /// What the key does while the control is focused.
  final String description;
}

/// A semantic notification that a field's answer value changed.
///
/// Focus, cursor, selection, expansion, and visibility transitions do not
/// produce this event. The event deliberately does not carry the answer:
/// consumers read a fresh live value or snapshot from the controller.
///
/// ```dart
/// controller.addAnswerChangeListener((change) {
///   print('${change.label} changed on field set ${change.fieldSetIndex}');
/// });
/// ```
final class FormAnswerChange {
  const FormAnswerChange({required this.label, this.fieldSetIndex});

  /// The submission-map label of the changed field.
  final String label;

  /// The owning paginated field set index, when the field belongs to one.
  final int? fieldSetIndex;
}

/// A deterministic, live view of one registered field.
///
/// The view never owns or copies the answer. [value] and [readValue] read
/// through the live field-owned reader at call time.
///
/// Views are created by form registration rather than constructed by host
/// code. Inspect their public coordinates and live answer like this:
///
/// ```dart
/// for (final field in controller.fieldViews) {
///   print('${field.label} (${field.fieldSetIndex}): ${field.value}');
/// }
/// ```
final class FormFieldView {
  const FormFieldView({
    required this.label,
    required this._readValue,
    this.fieldSetIndex,
    this._controlKind,
    this._sensitive,
    this._description,
    this._keyHelp,
    this._valueFormatter,
  });

  /// The label used as this field's key in the submission map.
  final String label;

  /// The zero-based field set owning this field in a paginated form, if any.
  final int? fieldSetIndex;

  final Object? Function() _readValue;
  final String Function()? _controlKind;
  final bool Function()? _sensitive;
  final String? Function()? _description;
  final List<FormKeyHelp> Function()? _keyHelp;
  final String? Function(Object? value)? _valueFormatter;

  /// The current live answer value.
  Object? get value => _readValue();

  /// Reads the current live answer value.
  Object? readValue() => value;

  /// The field's control/display kind, such as `text` or `single choice`.
  String get controlKind => _controlKind?.call() ?? 'field';

  /// Whether display surfaces should mask this answer by default.
  bool get isSensitive => _sensitive?.call() ?? false;

  /// Host- or field-supplied explanatory text for help/review surfaces.
  String? get description => _description?.call();

  /// Control-specific key help rows supplied by the field.
  List<FormKeyHelp> get keyHelp =>
      List.unmodifiable(_keyHelp?.call() ?? const <FormKeyHelp>[]);

  /// Formats [value] using field-specific display metadata, if supplied.
  String? formatValue(Object? value) => _valueFormatter?.call(value);
}

/// Owns form coordination without owning field values.
///
/// A [FormController] tracks registration tokens in deterministic
/// registration order, label/value readers supplied by live field states,
/// focus participant metadata, and the active field set index for paginated
/// forms. It never stores or mirrors field values: [snapshot] reads them
/// from the registered readers at the moment it is called.
class FormController implements Listenable {
  final _participants = <int, _Participant>{};
  final _listeners = <void Function()>[];
  final _answerListeners = <void Function(FormAnswerChange)>[];
  var _nextToken = 0;
  var _registrationVersion = 0;
  int? _focusedToken;
  var _activeFieldSetIndex = 0;
  String? _activeFieldSetName;

  /// The zero-based active field set index in a paginated or rotating
  /// form. Always zero for single forms.
  int get activeFieldSetIndex => _activeFieldSetIndex;

  /// The active rotating field set name, when this controller belongs to
  /// a rotating form. Null for single and paginated forms.
  String? get activeFieldSetName => _activeFieldSetName;

  /// Incremented each time a participant registers.
  ///
  /// Unregistration, focus moves, and field set changes do not advance the
  /// version, so listeners can distinguish mount/registration cascades
  /// from teardown and traversal notifications.
  int get registrationVersion => _registrationVersion;

  /// Registers a field under [label] with a live value reader.
  ///
  /// [fieldSetIndex] is the zero-based field set the field belongs to, or null when
  /// the field is not part of a paginated field set. Duplicate labels are a
  /// configuration error and are rejected immediately because they cannot
  /// produce an unambiguous submission map.
  ///
  /// Returns the registration token used for focus queries and
  /// [unregister].
  ///
  /// ```dart
  /// final token = controller.registerField(
  ///   'host',
  ///   () => 'example.com',
  ///   fieldSetIndex: 0,
  ///   controlKind: () => 'text input',
  ///   sensitive: () => false,
  ///   description: () => 'Server host name',
  ///   keyHelp: () => const [
  ///     FormKeyHelp(key: 'Ctrl+U', description: 'Clear the input'),
  ///   ],
  ///   valueFormatter: (value) => value?.toString(),
  ///   capturesInput: () => false,
  /// );
  /// ```
  int registerField(
    String label,
    Object? Function() readValue, {
    int? fieldSetIndex,
    String Function()? controlKind,
    bool Function()? sensitive,
    String? Function()? description,
    List<FormKeyHelp> Function()? keyHelp,
    String? Function(Object? value)? valueFormatter,
    bool Function()? capturesInput,
  }) {
    if (_participants.values.any((p) => p.label == label)) {
      throw ArgumentError.value(
        label,
        'label',
        'Duplicate form field label: "$label" is already registered',
      );
    }
    return _addParticipant(
      _Participant(
        label: label,
        readValue: readValue,
        fieldSetIndex: fieldSetIndex,
        controlKind: controlKind,
        sensitive: sensitive,
        description: description,
        keyHelp: keyHelp,
        valueFormatter: valueFormatter,
        capturesInput: capturesInput,
      ),
    );
  }

  /// Registers a focusable action that contributes no answer entry.
  ///
  /// ```dart
  /// final token = controller.registerAction(
  ///   fieldSetIndex: 0,
  ///   focusableWhen: () => true,
  ///   activate: () => print('action activated'),
  /// );
  /// ```
  int registerAction({
    int? fieldSetIndex,
    bool Function()? focusableWhen,
    void Function()? activate,
  }) {
    return _addParticipant(
      _Participant(
        fieldSetIndex: fieldSetIndex,
        focusableWhen: focusableWhen,
        activate: activate,
      ),
    );
  }

  int _addParticipant(_Participant participant) {
    final token = _nextToken++;
    _participants[token] = participant;
    _registrationVersion++;
    _focusedToken ??= token;
    _notify();
    return token;
  }

  /// Removes a previously registered participant.
  void unregister(int token) {
    if (_participants.remove(token) == null) {
      return;
    }
    if (_focusedToken == token) {
      _focusedToken = null;
      final active = _activeTokens();
      if (active.isNotEmpty) {
        _focusedToken = active.first;
      }
    }
    _notify();
  }

  /// Whether [token] currently holds form focus.
  bool isFocused(int token) => _focusedToken == token;

  /// Changes the active field set and moves focus to the first
  /// participant reachable on it.
  ///
  /// [name] records the active field set's name for rotating forms; it is
  /// unused by paginated and single forms.
  void setActiveFieldSet(int index, [String? name]) {
    _activeFieldSetName = name;
    if (index == _activeFieldSetIndex) {
      return;
    }
    _activeFieldSetIndex = index;
    final active = _activeTokens();
    _focusedToken = active.isEmpty ? null : active.first;
    _notify();
  }

  /// Whether a field with [label] is currently registered.
  bool hasField(String label) =>
      _participants.values.any((p) => p.label == label);

  /// Reveals and focuses the registered field with [label].
  ///
  /// When the field belongs to an inactive field set in a paginated form, this
  /// activates that field set first and then focuses the field. Returns `true`
  /// when a matching field is found and can be focused, and `false` when
  /// [label] is absent or currently unfocusable.
  bool revealField(String label) {
    for (final entry in _participants.entries) {
      if (entry.value.label != label) {
        continue;
      }
      if (!(entry.value.focusableWhen?.call() ?? true)) {
        return false;
      }
      final targetSet = entry.value.fieldSetIndex;
      final setChanged = targetSet != null && targetSet != _activeFieldSetIndex;
      if (setChanged) {
        _activeFieldSetIndex = targetSet;
      }
      if (_focusedToken != entry.key || setChanged) {
        _focusedToken = entry.key;
        _notify();
      }
      return true;
    }
    return false;
  }

  /// Moves focus to the first field participant in traversal order.
  ///
  /// Field participants are those registered with a label; actions and
  /// other non-field participants are skipped. Returns true when a field
  /// participant exists, whether or not focus actually moved.
  bool focusFirstField() {
    for (final token in _activeTokens()) {
      if (_participants[token]?.label != null) {
        if (_focusedToken != token) {
          _focusedToken = token;
          _notify();
        }
        return true;
      }
    }
    return false;
  }

  /// Activates the currently focused registered action, if any.
  ///
  /// Returns true when the focused participant is an action with an
  /// activation callback. Fields and unfocused actions return false.
  bool activateFocusedAction() {
    final participant = _participants[_focusedToken];
    final activate = participant?.activate;
    if (participant == null || activate == null) {
      return false;
    }
    if (!(participant.focusableWhen?.call() ?? true)) {
      return false;
    }
    activate();
    return true;
  }

  /// Whether the currently focused participant is in a modal input state.
  ///
  /// Field components use this for temporary pickers or editors whose keys
  /// must remain inside the field rather than activating form-level modes.
  bool get focusedParticipantCapturesInput {
    return _participants[_focusedToken]?.capturesInput?.call() ?? false;
  }

  /// Moves focus through the active participants in registration order,
  /// wrapping at the ends.
  void moveFocus(int delta) {
    final active = _activeTokens();
    if (active.isEmpty) {
      _focusedToken = null;
      return;
    }
    final current = active.indexOf(_focusedToken ?? -1);
    final next = current < 0
        ? 0
        : (current + delta + active.length) % active.length;
    if (_focusedToken != active[next]) {
      _focusedToken = active[next];
      _notify();
    }
  }

  /// Participants that can currently receive focus: set-less participants
  /// plus those on the active field set. Inactive-set participants are skipped.
  List<int> _activeTokens() {
    return [
      for (final entry in _participants.entries)
        if ((entry.value.fieldSetIndex == null ||
                entry.value.fieldSetIndex == _activeFieldSetIndex) &&
            (entry.value.focusableWhen?.call() ?? true))
          entry.key,
    ];
  }

  /// Deterministic registration-order live views of every mounted field.
  ///
  /// The order intentionally matches [snapshot]. Inactive paginated field sets
  /// remain visible because their fields stay mounted; unmounted rotating
  /// field sets naturally have no live field views.
  List<FormFieldView> get fieldViews {
    return [
      for (final participant in _participants.values)
        if (participant.label != null && participant.readValue != null)
          FormFieldView(
            label: participant.label!,
            readValue: participant.readValue!,
            fieldSetIndex: participant.fieldSetIndex,
            controlKind: participant.controlKind,
            sensitive: participant.sensitive,
            description: participant.description,
            keyHelp: participant.keyHelp,
            valueFormatter: participant.valueFormatter,
          ),
    ];
  }

  /// Registers a listener for semantic answer changes only.
  void addAnswerChangeListener(void Function(FormAnswerChange) listener) {
    _answerListeners.add(listener);
  }

  /// Removes a previously registered answer-change listener.
  void removeAnswerChangeListener(void Function(FormAnswerChange) listener) {
    _answerListeners.remove(listener);
  }

  /// Emits a semantic answer-change notification for a registered field.
  ///
  /// Field states call this after their answer reader's value has changed.
  /// The controller performs no value comparison or ownership itself.
  void notifyAnswerChanged(int token) {
    final participant = _participants[token];
    final label = participant?.label;
    if (participant == null || label == null) {
      return;
    }
    final change = FormAnswerChange(
      label: label,
      fieldSetIndex: participant.fieldSetIndex,
    );
    for (final listener in List.of(_answerListeners)) {
      listener(change);
    }
    _notify();
  }

  /// Materializes the fixed label-keyed submission map at this moment.
  ///
  /// Values appear in deterministic registration order and include every
  /// registered field, including fields on inactive field sets. Mutable
  /// collection values are defensively copied and the returned map is
  /// unmodifiable, so later edits cannot mutate the emission.
  Map<String, Object?> snapshot() {
    final result = <String, Object?>{};
    for (final participant in _participants.values) {
      final label = participant.label;
      final readValue = participant.readValue;
      if (label == null || readValue == null) {
        continue;
      }
      result[label] = _defensiveCopy(readValue());
    }
    return Map.unmodifiable(result);
  }

  static Object? _defensiveCopy(Object? value) {
    if (value is List) {
      return List.unmodifiable(value);
    }
    if (value is Set) {
      return Set.unmodifiable(value);
    }
    if (value is Map) {
      return Map.unmodifiable(value);
    }
    return value;
  }

  @override
  void addListener(void Function() listener) {
    _listeners.add(listener);
  }

  @override
  void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }

  void _notify() {
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }
}

class _Participant {
  _Participant({
    this.label,
    this.readValue,
    this.fieldSetIndex,
    this.focusableWhen,
    this.controlKind,
    this.sensitive,
    this.description,
    this.keyHelp,
    this.valueFormatter,
    this.capturesInput,
    this.activate,
  });

  final String? label;
  final Object? Function()? readValue;
  final int? fieldSetIndex;
  final bool Function()? focusableWhen;
  final String Function()? controlKind;
  final bool Function()? sensitive;
  final String? Function()? description;
  final List<FormKeyHelp> Function()? keyHelp;
  final String? Function(Object? value)? valueFormatter;
  final bool Function()? capturesInput;
  final void Function()? activate;
}
