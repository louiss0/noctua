import 'package:nocterm/nocterm.dart';

import '../core/form_action.dart';
import '../core/form_controller.dart';
import '../core/form_field.dart';
import '../core/form_interaction.dart';
import '../core/form_layout.dart';
import '../core/form_scope.dart';

/// A form that presents all of its field components together in one body.
///
/// A single form is composition plus aggregation: it arranges sibling
/// field components in deterministic order, provides Tab/Shift+Tab focus
/// traversal through the visible fields and actions, and emits one fixed
/// label-keyed map when the user activates Submit. It has no page model
/// and no validation gate: the consuming application decides what the
/// emitted values mean and what happens next.
///
/// ### Basic usage
///
/// ```dart
/// SingleForm(
///   onSubmit: (values) => print(values),
///   children: const [
///     TextInput(label: 'name'),
///     EmailInput(label: 'email'),
///   ],
/// );
/// ```
///
/// ### Custom submit button (`submitLabel`)
///
/// Use [submitLabel] to match the action to the workflow instead of the
/// default `'Submit'`:
///
/// ```dart
/// SingleForm(
///   submitLabel: 'Create project',
///   onSubmit: (values) => print(values),
///   children: const [
///     TextInput(label: 'project name'),
///   ],
/// );
/// ```
///
/// ### External coordination (`controller`)
///
/// Supply a [FormController] via [controller] when the parent needs to read
/// a live snapshot before submit or drive focus programmatically:
///
/// ```dart
/// final controller = FormController();
///
/// SingleForm(
///   controller: controller,
///   onSubmit: (values) => print(values),
///   children: const [
///     TextInput(label: 'host'),
///     IntegerStepperField(label: 'port', initialValue: 8080),
///   ],
/// );
/// ```
class SingleForm extends StatefulComponent {
  const SingleForm({
    super.key,
    required this.children,
    required this.onSubmit,
    this.submitLabel = 'Submit',
    this.controller,
    this.layout = const FormLayout(),
    this.helpChord = const FormKeyChord.ctrl(LogicalKey.keyO),
    this.navigationChord = const FormKeyChord.ctrl(LogicalKey.keyX),
    this.vimNavigation = false,
    this.leadingHelpSections = const [],
    this.trailingHelpSections = const [],
    this.fieldHelpHints = const {},
  });

  /// The form body, typically field components in display order.
  final List<Component> children;

  /// Called with the fixed label-keyed submission map when Submit is
  /// activated. Validation, side effects, and closing behavior belong to
  /// the consuming application.
  final void Function(Map<String, Object?> values) onSubmit;

  /// The visible label of the submit action.
  final String submitLabel;

  /// An externally owned controller. When omitted the form creates and
  /// owns one. Supply one to inspect focus or drive the form externally.
  final FormController? controller;

  /// Body arrangement and Submit alignment for this form.
  final FormLayout layout;

  /// Help activation chord, or null to disable generated help keyboard access.
  ///
  /// The default is Ctrl+O because Nocterm reserves Ctrl+G globally for its
  /// debug overlay before application components can receive the key.
  final FormKeyChord? helpChord;

  /// Navigation-mode activation chord, or null to disable modal navigation.
  final FormKeyChord? navigationChord;

  /// Whether Vim aliases are active in navigation mode.
  final bool vimNavigation;

  /// Host-provided help sections inserted before generated help.
  final List<FormHelpSection> leadingHelpSections;

  /// Host-provided help sections appended after generated help.
  final List<FormHelpSection> trailingHelpSections;

  /// Additional host-provided hint lines keyed by field label.
  final Map<String, List<String>> fieldHelpHints;

  @override
  State<SingleForm> createState() => _SingleFormState();
}

class _SingleFormState extends State<SingleForm> {
  late final FormController _controller =
      component.controller ?? FormController();

  @override
  void initState() {
    super.initState();
    validateUniqueFormFieldLabels(component.children);
  }

  void _submit() {
    component.onSubmit(_controller.snapshot());
  }

  bool _handleRootKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.tab) {
      _controller.moveFocus(event.isShiftPressed ? -1 : 1);
      return true;
    }
    return false;
  }

  Component _submitRegion() {
    final action = FormAction(
      label: component.submitLabel,
      primary: true,
      onActivated: _submit,
    );
    final alignment = component.layout.actionAlignment;
    if (alignment == null) {
      return Row(children: [action]);
    }
    return Row(mainAxisAlignment: alignment, children: [action]);
  }

  @override
  Component build(BuildContext context) {
    return FormScope(
      controller: _controller,
      child: FormStructureScope(
        describe: () =>
            const FormStructureDescription(kind: FormStructureKind.single),
        navigateStructural: (_) => false,
        child: FormInteractionShell(
          controller: _controller,
          helpChord: component.helpChord,
          navigationChord: component.navigationChord,
          vimNavigation: component.vimNavigation,
          leadingHelpSections: component.leadingHelpSections,
          trailingHelpSections: component.trailingHelpSections,
          fieldHelpHints: component.fieldHelpHints,
          child: Focusable(
            focused: true,
            onKeyEvent: _handleRootKey,
            child: FormBodyLayout(
              layout: component.layout,
              children: component.children,
              trailing: _submitRegion(),
            ),
          ),
        ),
      ),
    );
  }
}
