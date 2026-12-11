/// Reusable primitives for structural input enforcement.
///
/// These primitives model whether text is structurally possible and whether it
/// is complete. They never filter or rewrite input: an insertion is either
/// applied exactly and atomically, or rejected without changing state.
library;

/// The result of attempting one structural text insertion.
final class StructuralInsertionResult {
  const StructuralInsertionResult._(this.accepted, this.rejectionReason);

  /// An accepted insertion.
  const StructuralInsertionResult.accepted() : this._(true, null);

  /// A rejected insertion with user-presentable [rejectionReason].
  const StructuralInsertionResult.rejected(String rejectionReason)
    : this._(false, rejectionReason);

  /// Whether the insertion was applied atomically.
  final bool accepted;

  /// Why the insertion was rejected, or null when accepted.
  final String? rejectionReason;
}

/// A state-owned, atomic constrained-text model.
///
/// [isPossible] must accept every honest transient editing prefix as well as
/// complete text. [parseComplete] returns the typed answer only for complete
/// text and null for blank, partial, or impossible text. The model performs no
/// validation of domain acceptability.
final class StructuralTextModel<T> {
  StructuralTextModel({
    String initialText = '',
    required bool Function(String text) isPossible,
    required T? Function(String text) parseComplete,
    String rejectionReason = 'input does not fit the required structure',
  }) : _isPossible = isPossible,
       _parseComplete = parseComplete,
       _rejectionReason = rejectionReason {
    if (!isPossible(initialText)) {
      throw ArgumentError.value(
        initialText,
        'initialText',
        'is not structurally possible',
      );
    }
    _text = initialText;
  }

  final bool Function(String text) _isPossible;
  final T? Function(String text) _parseComplete;
  final String _rejectionReason;
  late String _text;

  /// The exact visible text. It is never silently rewritten.
  String get text => _text;

  /// Whether the text is empty.
  bool get isBlank => _text.isEmpty;

  /// Whether the current text is structurally possible.
  bool get isPossible => _isPossible(_text);

  /// The typed value for complete text, or null for blank or partial input.
  T? get value => _parseComplete(_text);

  /// Computes the exact text produced by replacing `[start, end)` with
  /// [insertion], without applying it.
  String candidateAfterInsertion(String insertion, {int? start, int? end}) {
    final replacementStart = (start ?? _text.length).clamp(0, _text.length);
    final replacementEnd = (end ?? replacementStart).clamp(
      replacementStart,
      _text.length,
    );
    return _text.replaceRange(replacementStart, replacementEnd, insertion);
  }

  /// Whether replacing `[start, end)` with [insertion] would produce
  /// structurally possible text.
  bool canInsert(String insertion, {int? start, int? end}) {
    return _isPossible(
      candidateAfterInsertion(insertion, start: start, end: end),
    );
  }

  /// Atomically inserts [insertion], replacing `[start, end)` when supplied.
  ///
  /// The whole candidate must be structurally possible. Otherwise no part of
  /// the insertion is applied.
  StructuralInsertionResult insert(String insertion, {int? start, int? end}) {
    final candidate = candidateAfterInsertion(
      insertion,
      start: start,
      end: end,
    );
    if (!_isPossible(candidate)) {
      return StructuralInsertionResult.rejected(_rejectionReason);
    }
    _text = candidate;
    return const StructuralInsertionResult.accepted();
  }

  /// Atomically replaces all text with [replacement].
  StructuralInsertionResult replace(String replacement) {
    if (!_isPossible(replacement)) {
      return StructuralInsertionResult.rejected(_rejectionReason);
    }
    _text = replacement;
    return const StructuralInsertionResult.accepted();
  }

  /// Removes the character before [offset], or the final character when no
  /// offset is supplied. Deletion is always structurally permitted.
  bool backspace({int? offset}) {
    if (_text.isEmpty) return false;
    final at = (offset ?? _text.length).clamp(1, _text.length);
    _text = _text.replaceRange(at - 1, at, '');
    return true;
  }

  /// Clears all text. Deletion is always structurally permitted.
  void clear() => _text = '';
}
