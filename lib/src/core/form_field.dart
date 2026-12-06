import 'package:nocterm/nocterm.dart';

import 'form_controller.dart';
import 'form_scope.dart';

/// Base contract for a state-owning form field component.
///
/// Every field component owns its editing state and current answer state,
/// has a required [label] used as its key in form emissions, and can be
/// mounted and used on its own without a form. Subclasses expose their
/// current value through [FormFieldState.readValue]; the form reads it live
/// at submission time and never takes ownership of it.
abstract class StatefulFormField extends StatefulComponent {
  const StatefulFormField({
    super.key,
    required this.label,
    this.standaloneFocused = true,
  });

  /// The unique label under which this field's value appears in emissions.
  final String label;

  /// Whether the field is keyboard-focused when used outside any form.
  ///
  /// Inside a form the controller decides focus and this is ignored.
  final bool standaloneFocused;
}

/// State base class implementing the form registration contract.
///
/// Handles registration with the nearest form when one exists,
/// controller-managed focus participation, page awareness for paginated
/// forms, and standalone operation when no form exists. Subclasses
/// implement [readValue] to expose their current answer and use [isFocused]
/// to drive their local [Focusable] and rendering.
abstract class FormFieldState<T extends StatefulFormField> extends State<T> {
  FormController? _controller;
  int? _token;
  int? _pageIndex;

  /// Exposes the current answer value for form aggregation.
  ///
  /// Called by the form at submission time; the field remains the sole
  /// owner of the underlying state.
  Object? readValue();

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

  /// The index of the paginated page this field belongs to, or null when
  /// the field is not inside a paginated page.
  int? get pageIndex => _pageIndex;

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
    final pageIndex = FormPageScope.maybeOf(context)?.index;
    if (controller == _controller && pageIndex == _pageIndex) {
      return;
    }
    _unregister();
    _controller = controller;
    _pageIndex = pageIndex;
    if (controller != null) {
      _token = controller.registerField(
        component.label,
        readValue,
        pageIndex: pageIndex,
      );
      controller.addListener(_handleControllerChange);
    }
  }

  @override
  void dispose() {
    _unregister();
    super.dispose();
  }

  void _unregister() {
    final controller = _controller;
    final token = _token;
    if (controller != null && token != null) {
      controller.removeListener(_handleControllerChange);
      controller.unregister(token);
    }
    _controller = null;
    _token = null;
  }

  void _handleControllerChange() {
    if (mounted && _elementActive) {
      setState(() {});
    }
  }
}
