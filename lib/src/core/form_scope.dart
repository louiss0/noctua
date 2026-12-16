import 'package:nocterm/nocterm.dart';

import 'form_controller.dart';

/// Exposes a [FormController] to descendant field and action components.
///
/// Fields and actions look up the nearest [FormScope] to register their
/// value readers and participate in controller-managed focus traversal.
/// Components work standalone when no scope is present.
///
/// ```dart
/// FormScope(
///   controller: FormController(),
///   child: const TextInput(label: 'host'),
/// )
/// ```
class FormScope extends InheritedComponent {
  const FormScope({super.key, required this.controller, required super.child});

  /// The controller coordinating this form subtree.
  final FormController controller;

  /// Returns the controller of the nearest enclosing [FormScope], or null
  /// when the component is not inside a form.
  static FormController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedComponentOfExactType<FormScope>()
        ?.controller;
  }

  /// Returns the controller of the nearest enclosing [FormScope].
  ///
  /// Throws when no form scope exists; use [maybeOf] when standalone use
  /// is supported.
  static FormController of(BuildContext context) {
    final controller = maybeOf(context);
    if (controller == null) {
      throw StateError('No FormScope found in the component tree');
    }
    return controller;
  }

  @override
  bool updateShouldNotify(FormScope oldComponent) {
    return controller != oldComponent.controller;
  }
}

/// Exposes the enclosing form's submission trigger to descendants.
///
/// Body components such as `FormSubmitAction` look up the nearest
/// [FormSubmitScope] to emit the form's submission without knowing which
/// container surrounds them. Every form container provides one alongside
/// its [FormScope].
///
/// ```dart
/// FormSubmitScope(
///   submit: () => print('submit the form'),
///   child: const FormSubmitAction(label: 'Save'),
/// )
/// ```
class FormSubmitScope extends InheritedComponent {
  const FormSubmitScope({
    super.key,
    required this.submit,
    required super.child,
  });

  /// Emits the form's submission exactly as its shell submit action would.
  final void Function() submit;

  /// Returns the submit trigger of the nearest enclosing [FormSubmitScope],
  /// or null when the component is not inside a form.
  static void Function()? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedComponentOfExactType<FormSubmitScope>()
        ?.submit;
  }

  /// Returns the submit trigger of the nearest enclosing [FormSubmitScope].
  ///
  /// Throws when no form exists above the component.
  static void Function() of(BuildContext context) {
    final submit = maybeOf(context);
    if (submit == null) {
      throw StateError('No FormSubmitScope found in the component tree');
    }
    return submit;
  }

  @override
  bool updateShouldNotify(FormSubmitScope oldComponent) {
    return submit != oldComponent.submit;
  }
}

/// Exposes the field set index to descendants of a paginated form
/// field set.
///
/// Every field set of a paginated form stays mounted for its whole
/// lifetime. Inactive sets are invisible, unfocusable, and unreachable;
/// the scope tells participants which set they belong to so the
/// controller can skip them during traversal while their state is
/// retained.
///
/// ```dart
/// FieldSetScope(
///   index: 1,
///   child: const TextInput(label: 'email'),
/// )
/// ```
class FieldSetScope extends InheritedComponent {
  const FieldSetScope({super.key, required this.index, required super.child});

  /// The zero-based index of this field set within the paginated form.
  final int index;

  /// Returns the nearest enclosing [FieldSetScope], or null when the
  /// component is not inside a paginated field set.
  static FieldSetScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedComponentOfExactType<FieldSetScope>();
  }

  @override
  bool updateShouldNotify(FieldSetScope oldComponent) {
    return index != oldComponent.index;
  }
}
