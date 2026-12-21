import 'package:nocterm/nocterm.dart' show Listenable;

/// One control-specific key row inside a field's generated-help entry.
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

/// The single canonical component-owned generated-help contract.
///
/// A field state returns one of these from `FormFieldState.fieldHelp`. It
/// carries exactly one explanatory prose value and an ordered list of key
/// rows. The form renders the explanation and keys as fixed slots; a field
/// cannot define sections, menus, styling, or layout.
///
/// ```dart
/// const FormFieldHelp(
///   explanation: 'Typing edits the answer; Ctrl+U clears it.',
///   keys: [FormKeyHelp(key: 'Ctrl+U', description: 'Clear the answer')],
/// )
/// ```
final class FormFieldHelp {
  const FormFieldHelp({
    this.explanation = '',
    this.keys = const <FormKeyHelp>[],
  });

  /// Built-in control behavior and restrictions, in presentation order.
  ///
  /// Blank explanations are omitted by the help surface rather than shown as
  /// an empty heading.
  final String explanation;

  /// Ordered key rows, current-state keys first.
  final List<FormKeyHelp> keys;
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
    this._fieldHelp,
  });

  /// The label used as this field's key in the submission map.
  final String label;

  /// The zero-based field set owning this field in a paginated form, if any.
  final int? fieldSetIndex;

  final Object? Function() _readValue;
  final String Function()? _controlKind;
  final bool Function()? _sensitive;
  final FormFieldHelp Function()? _fieldHelp;

  /// The current live answer value.
  Object? get value => _readValue();

  /// Reads the current live answer value.
  Object? readValue() => value;

  /// The field's control/display kind, such as `text` or `single choice`.
  String get controlKind => _controlKind?.call() ?? 'field';

  /// Whether display surfaces should mask this answer by default.
  bool get isSensitive => _sensitive?.call() ?? false;

  /// The component-owned generated-help content for this field.
  ///
  /// Each call reads the field's live `fieldHelp`; generated help captures
  /// one snapshot when it opens.
  FormFieldHelp get fieldHelp => _fieldHelp?.call() ?? const FormFieldHelp();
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
  ///   fieldHelp: () => const FormFieldHelp(
  ///     explanation: 'Typing edits the host name; Ctrl+U clears it.',
  ///     keys: [FormKeyHelp(key: 'Ctrl+U', description: 'Clear the input')],
  ///   ),
  ///   capturesInput: () => false,
  /// );
  /// ```
  int registerField(
    String label,
    Object? Function() readValue, {
    int? fieldSetIndex,
    String Function()? controlKind,
    bool Function()? sensitive,
    FormFieldHelp Function()? fieldHelp,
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
        fieldHelp: fieldHelp,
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

  /// The label of the focused participant when it is a field, or null when
  /// focus rests on an action, a non-field participant, or nothing.
  ///
  /// Generated help uses this to anchor the focused field's entry near the
  /// top of its viewport.
  String? get focusedFieldLabel => _participants[_focusedToken]?.label;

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
      if (!_isFocusable(entry.value)) {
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

  bool _focusParticipant(int token) {
    final participant = _participants[token];
    if (participant == null || !_canReceiveFocusNow(participant)) {
      return false;
    }
    if (_focusedToken != token) {
      _focusedToken = token;
      _notify();
    }
    return true;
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
    if (!_isFocusable(participant)) {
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
        if (_canReceiveFocusNow(entry.value)) entry.key,
    ];
  }

  bool _isFocusable(_Participant participant) {
    return participant.focusableWhen?.call() ?? true;
  }

  bool _canReceiveFocusNow(_Participant participant) {
    final fieldSetIndex = participant.fieldSetIndex;
    return (fieldSetIndex == null || fieldSetIndex == _activeFieldSetIndex) &&
        _isFocusable(participant);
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
            fieldHelp: participant.fieldHelp,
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
    this.fieldHelp,
    this.capturesInput,
    this.activate,
  });

  final String? label;
  final Object? Function()? readValue;
  final int? fieldSetIndex;
  final bool Function()? focusableWhen;
  final String Function()? controlKind;
  final bool Function()? sensitive;
  final FormFieldHelp Function()? fieldHelp;
  final bool Function()? capturesInput;
  final void Function()? activate;
}

/// Moves form focus directly to an active participant in [controller].
///
/// This is internal infrastructure for interactive review rows and is hidden
/// from the public export. It lives beside [FormController] because Dart
/// privacy is library-scoped.
bool focusFormControllerParticipant(FormController controller, int token) {
  return controller._focusParticipant(token);
}
