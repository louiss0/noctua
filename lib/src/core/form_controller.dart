import 'package:nocterm/nocterm.dart' show Listenable;

/// Control-specific keyboard help supplied by a field component.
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
final class FormAnswerChange {
  const FormAnswerChange({required this.label, this.pageIndex});

  /// The submission-map label of the changed field.
  final String label;

  /// The owning paginated page index, when the field belongs to one.
  final int? pageIndex;
}

/// A deterministic, live view of one registered field.
///
/// The view never owns or copies the answer. [value] and [readValue] read
/// through the live field-owned reader at call time.
final class FormFieldView {
  const FormFieldView({
    required this.label,
    required Object? Function() readValue,
    this.pageIndex,
    String Function()? controlKind,
    bool Function()? sensitive,
    String? Function()? description,
    List<FormKeyHelp> Function()? keyHelp,
    String? Function(Object? value)? valueFormatter,
  }) : _readValue = readValue,
       _controlKind = controlKind,
       _sensitive = sensitive,
       _description = description,
       _keyHelp = keyHelp,
       _valueFormatter = valueFormatter;

  /// The label used as this field's key in the submission map.
  final String label;

  /// The zero-based page owning this field in a paginated form, if any.
  final int? pageIndex;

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
/// focus participant metadata, and the active page index for paginated
/// forms. It never stores or mirrors field values: [snapshot] reads them
/// from the registered readers at the moment it is called.
class FormController implements Listenable {
  final _participants = <int, _Participant>{};
  final _listeners = <void Function()>[];
  final _answerListeners = <void Function(FormAnswerChange)>[];
  var _nextToken = 0;
  var _registrationVersion = 0;
  int? _focusedToken;
  var _activePageIndex = 0;

  int? _activeEntryIndex;
  String? _activeEntryName;

  /// The active rotating entry index, when this controller belongs to a
  /// rotating form. Null for single and paginated forms.
  int? get activeEntryIndex => _activeEntryIndex;

  /// The active rotating entry name, when this controller belongs to a
  /// rotating form. Null for single and paginated forms.
  String? get activeEntryName => _activeEntryName;

  /// Sets the active rotating entry context atomically.
  void setActiveEntry(int index, String name) {
    _activeEntryIndex = index;
    _activeEntryName = name;
  }

  /// Incremented each time a participant registers.
  ///
  /// Unregistration, focus moves, and page changes do not advance the
  /// version, so listeners can distinguish mount/registration cascades
  /// from teardown and traversal notifications.
  int get registrationVersion => _registrationVersion;

  /// Registers a field under [label] with a live value reader.
  ///
  /// [pageIndex] is the zero-based page the field belongs to, or null when
  /// the field is not part of a paginated page. Duplicate labels are a
  /// configuration error and are rejected immediately because they cannot
  /// produce an unambiguous submission map.
  ///
  /// Returns the registration token used for focus queries and
  /// [unregister].
  int registerField(
    String label,
    Object? Function() readValue, {
    int? pageIndex,
    String Function()? controlKind,
    bool Function()? sensitive,
    String? Function()? description,
    List<FormKeyHelp> Function()? keyHelp,
    String? Function(Object? value)? valueFormatter,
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
        pageIndex: pageIndex,
        controlKind: controlKind,
        sensitive: sensitive,
        description: description,
        keyHelp: keyHelp,
        valueFormatter: valueFormatter,
      ),
    );
  }

  /// Registers a focusable action that contributes no answer entry.
  int registerAction({
    int? pageIndex,
    bool Function()? focusableWhen,
    void Function()? activate,
  }) {
    return _addParticipant(
      _Participant(
        pageIndex: pageIndex,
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

  /// The zero-based active page index for paginated forms.
  int get activePageIndex => _activePageIndex;

  /// Changes the active page and moves focus to the first participant
  /// reachable on that page.
  void setActivePage(int index) {
    if (index == _activePageIndex) {
      return;
    }
    _activePageIndex = index;
    final active = _activeTokens();
    _focusedToken = active.isEmpty ? null : active.first;
    _notify();
  }

  /// Whether a field with [label] is currently registered.
  bool hasField(String label) =>
      _participants.values.any((p) => p.label == label);

  /// Reveals and focuses the registered field with [label].
  ///
  /// When the field belongs to an inactive page in a paginated form, this
  /// activates that page first and then focuses the field. Returns `true`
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
      final targetPage = entry.value.pageIndex;
      final pageChanged = targetPage != null && targetPage != _activePageIndex;
      if (pageChanged) {
        _activePageIndex = targetPage;
      }
      if (_focusedToken != entry.key || pageChanged) {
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

  /// Participants that can currently receive focus: pageless participants
  /// plus those on the active page. Inactive-page participants are skipped.
  List<int> _activeTokens() {
    return [
      for (final entry in _participants.entries)
        if ((entry.value.pageIndex == null ||
                entry.value.pageIndex == _activePageIndex) &&
            (entry.value.focusableWhen?.call() ?? true))
          entry.key,
    ];
  }

  /// Deterministic registration-order live views of every mounted field.
  ///
  /// The order intentionally matches [snapshot]. Inactive paginated pages
  /// remain visible because their fields stay mounted; unmounted rotating
  /// entries naturally have no live field views.
  List<FormFieldView> get fieldViews {
    return [
      for (final participant in _participants.values)
        if (participant.label != null && participant.readValue != null)
          FormFieldView(
            label: participant.label!,
            readValue: participant.readValue!,
            pageIndex: participant.pageIndex,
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
      pageIndex: participant.pageIndex,
    );
    for (final listener in List.of(_answerListeners)) {
      listener(change);
    }
    _notify();
  }

  /// Materializes the fixed label-keyed submission map at this moment.
  ///
  /// Entries appear in deterministic registration order and include every
  /// registered field, including fields on inactive pages. Mutable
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
    this.pageIndex,
    this.focusableWhen,
    this.controlKind,
    this.sensitive,
    this.description,
    this.keyHelp,
    this.valueFormatter,
    this.activate,
  });

  final String? label;
  final Object? Function()? readValue;
  final int? pageIndex;
  final bool Function()? focusableWhen;
  final String Function()? controlKind;
  final bool Function()? sensitive;
  final String? Function()? description;
  final List<FormKeyHelp> Function()? keyHelp;
  final String? Function(Object? value)? valueFormatter;
  final void Function()? activate;
}
