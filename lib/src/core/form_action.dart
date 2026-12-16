import 'package:nocterm/nocterm.dart';

import '../ascii/ascii_chrome.dart';
import 'form_controller.dart';
import 'form_overflow.dart';
import 'form_scope.dart';

/// The ambient surface a [FormAction] is rendered on.
///
/// Determines which `on*` foreground role the unfocused action text uses:
/// [FormActionSurface.surface] pairs with `onSurface` on `surface`-filled
/// regions, while [FormActionSurface.canvas] pairs with `onBackground` on
/// the ordinary terminal canvas.
enum FormActionSurface {
  /// Rendered on a `surface`-filled region.
  surface,

  /// Rendered on the ordinary terminal canvas.
  canvas,
}

/// A primary action that emits the enclosing form's submission.
///
/// Placed inside a field set body — for example a review screen — this
/// action resolves the nearest [FormSubmitScope] and triggers the same
/// submission the form's own shell submit would emit, so the submit
/// button can live inside the body while the container keeps ownership
/// of the submission payload. Outside any form the action renders but
/// activating it does nothing.
///
/// ```dart
/// const FormSubmitAction(label: 'Publish release')
/// ```
///
/// Use [surface] to pair the unfocused foreground with the background it
/// is rendered on:
///
/// ```dart
/// const FormSubmitAction(
///   label: 'Publish release',
///   surface: FormActionSurface.canvas,
/// )
/// ```
class FormSubmitAction extends StatelessComponent {
  const FormSubmitAction({
    super.key,
    this.label = 'Submit',
    this.surface = FormActionSurface.surface,
  });

  /// The visible text of the action.
  final String label;

  /// The surface the action is rendered on.
  final FormActionSurface surface;

  @override
  Component build(BuildContext context) {
    final submit = FormSubmitScope.maybeOf(context);
    return FormAction(
      label: label,
      primary: true,
      surface: surface,
      onActivated: submit ?? () {},
    );
  }
}

/// A focusable form action such as Submit, Next, or Back.
///
/// Actions participate in the same controller-managed traversal order as
/// fields but never contribute answer entries to the submission map.
/// Enter or Space activates the action. Actions work standalone when no
/// form exists.
///
/// ### Basic usage
///
/// ```dart
/// FormAction(
///   label: 'Continue',
///   onActivated: () => print('activated'),
/// );
/// ```
///
/// ### Primary emphasis (`primary`)
///
/// Set [primary] to `true` to highlight the action with the theme's `primary`
/// fill and `onPrimary` foreground when focused:
///
/// ```dart
/// FormAction(
///   label: 'Submit',
///   primary: true,
///   onActivated: () => print('submitted'),
/// );
/// ```
///
/// ### Background pairing (`surface`)
///
/// Set [surface] to [FormActionSurface.canvas] when the action sits directly
/// on the terminal canvas (`onBackground`), or leave the default
/// [FormActionSurface.surface] when it sits on a `surface`-filled container
/// (`onSurface`):
///
/// ```dart
/// FormAction(
///   label: 'Cancel',
///   surface: FormActionSurface.canvas,
///   onActivated: () => print('cancelled'),
/// );
/// ```
///
/// ### Conditional focusability (`focusableWhen`)
///
/// Provide [focusableWhen] so the form controller skips the action during
/// Tab traversal whenever the predicate returns `false`:
///
/// ```dart
/// var canGoBack = false;
///
/// FormAction(
///   label: '< Back',
///   focusableWhen: () => canGoBack,
///   onActivated: () => print('back'),
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// Outside a form, [standaloneFocused] controls whether the action accepts
/// keyboard input (defaults to `true`). Inside a form it is ignored:
///
/// ```dart
/// FormAction(
///   label: 'Preview',
///   standaloneFocused: false,
///   onActivated: () {},
/// );
/// ```
class FormAction extends StatefulComponent {
  const FormAction({
    super.key,
    required this.label,
    required this.onActivated,
    this.primary = false,
    this.standaloneFocused = true,
    this.focusableWhen,
    this.surface = FormActionSurface.surface,
  });

  /// The visible text of the action.
  final String label;

  /// Invoked when the user activates the action with Enter or Space.
  final void Function() onActivated;

  /// Whether the action is rendered as the primary action.
  final bool primary;

  /// Whether the action is keyboard-focused when used outside any form.
  final bool standaloneFocused;

  /// Optional predicate consulted during focus traversal. When it returns
  /// false the action is skipped and cannot receive focus; when omitted the
  /// action is always focusable.
  final bool Function()? focusableWhen;

  /// The surface the action is rendered on. Selects the unfocused
  /// foreground role: `onSurface` for [FormActionSurface.surface] or
  /// `onBackground` for [FormActionSurface.canvas].
  final FormActionSurface surface;

  @override
  State<FormAction> createState() => _FormActionState();
}

class _FormActionState extends State<FormAction> {
  FormActionFocusTracker? _focusTracker;
  FormController? _controller;
  int? _token;
  int? _fieldSetIndex;
  final _overflowRegistration = FormOverflowParticipantRegistration();

  // `mounted` stays true while the element is inactive (deactivated but
  // not yet unmounted); controller notifications can arrive in that
  // window during a form switch, so setState must be gated on the
  // element lifecycle instead.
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

  bool get _focused {
    final controller = _controller;
    final token = _token;
    if (controller == null || token == null) {
      return component.standaloneFocused;
    }
    return controller.isFocused(token);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = FormScope.maybeOf(context);
    final fieldSetIndex = FieldSetScope.maybeOf(context)?.index;
    _focusTracker?._readers.remove(_readFocus);
    _focusTracker = FormActionFocusGroup._maybeOf(context);
    _focusTracker?._readers.add(_readFocus);
    if (controller == _controller && fieldSetIndex == _fieldSetIndex) {
      return;
    }
    _unregister();
    _controller = controller;
    _fieldSetIndex = fieldSetIndex;
    if (controller != null) {
      _token = controller.registerAction(
        fieldSetIndex: fieldSetIndex,
        focusableWhen: component.focusableWhen,
        activate: () => component.onActivated(),
      );
      controller.addListener(_handleControllerChange);
    }
    _syncOverflowRegistration();
  }

  bool _readFocus() => _elementActive && _focused;

  @override
  void dispose() {
    _focusTracker?._readers.remove(_readFocus);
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
      focused: () => _focused,
    );
  }

  bool? _renderedFocus;

  // Actions render only their own focus from the controller, so unrelated
  // registrations must not dirty them.
  void _handleControllerChange() {
    if (mounted && _elementActive) {
      final focused = _focused;
      if (focused != _renderedFocus) {
        _renderedFocus = focused;
        setState(() {});
      }
      final token = _token;
      if (token != null && _focused) {
        _overflowRegistration.reveal();
      }
    }
  }

  /// The unfocused foreground role paired with the action's surface:
  /// `onBackground` on the canvas, `onSurface` on a surface fill.
  Color _unfocusedForeground(TuiThemeData theme) {
    return switch (component.surface) {
      FormActionSurface.canvas => theme.onBackground,
      FormActionSurface.surface => theme.onSurface,
    };
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final focused = _focused;
    return Focusable(
      focused: focused,
      onKeyEvent: (event) {
        if (event.logicalKey == LogicalKey.enter ||
            event.logicalKey == LogicalKey.space) {
          component.onActivated();
          return true;
        }
        return false;
      },
      child: Text(
        AsciiChrome.actionLabel(context, component.label),
        style: TextStyle(
          color: focused
              ? (component.primary ? theme.onPrimary : theme.primary)
              : _unfocusedForeground(theme),
          backgroundColor: focused && component.primary ? theme.primary : null,
          fontWeight: focused ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }
}

/// Internal tracker reporting whether any [FormAction] mounted under a
/// [FormActionFocusGroup] holds form focus, so transient action groups can
/// move focus away before removing a focused action.
class FormActionFocusTracker {
  final _readers = <bool Function()>{};

  /// Whether any tracked action currently holds focus.
  bool get hasFocus => _readers.any((read) => read());
}

/// Internal scope that registers descendant [FormAction]s with [tracker].
class FormActionFocusGroup extends InheritedComponent {
  const FormActionFocusGroup({
    super.key,
    required this.tracker,
    required super.child,
  });

  final FormActionFocusTracker tracker;

  static FormActionFocusTracker? _maybeOf(BuildContext context) {
    final component = context
        .getElementForInheritedComponentOfExactType<FormActionFocusGroup>()
        ?.component;
    return component is FormActionFocusGroup ? component.tracker : null;
  }

  @override
  bool updateShouldNotify(FormActionFocusGroup oldComponent) =>
      !identical(tracker, oldComponent.tracker);
}
