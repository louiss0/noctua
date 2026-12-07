import 'package:nocterm/nocterm.dart' show Listenable;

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
  var _nextToken = 0;
  var _registrationVersion = 0;
  int? _focusedToken;
  var _activePageIndex = 0;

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
  }) {
    if (_participants.values.any((p) => p.label == label)) {
      throw ArgumentError.value(
        label,
        'label',
        'Duplicate form field label: "$label" is already registered',
      );
    }
    return _addParticipant(
      _Participant(label: label, readValue: readValue, pageIndex: pageIndex),
    );
  }

  /// Registers a focusable action that contributes no answer entry.
  int registerAction({int? pageIndex, bool Function()? focusableWhen}) {
    return _addParticipant(
      _Participant(pageIndex: pageIndex, focusableWhen: focusableWhen),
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
  });

  final String? label;
  final Object? Function()? readValue;
  final int? pageIndex;
  final bool Function()? focusableWhen;
}
