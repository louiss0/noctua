import 'package:nocterm/nocterm.dart';

import '../core/form_layout.dart';

/// The marker type for a form container's structural theme vocabulary.
///
/// Each structural form defines its own arrangement enum implementing this
/// interface — [PaginatedFormStructureTheme] for paginated forms and
/// [RotatingFormStructureTheme] for rotating forms — because the available
/// shell arrangements differ between containers. A [FieldSet] carrying a
/// `structureTheme` can only be used with a container that understands
/// that theme family; forms validate the family at mount and reject
/// mismatched values.
abstract interface class FormStructureTheme {}

/// One named, independently aggregated body of field components and
/// presentation children, shared by [PaginatedForm] and [RotatingForm].
///
/// [name] identifies the set in step headers, the rotating name strip,
/// [RotatingFormSubmission.formName], and [RotatingFormChange.activeName].
/// Names are trimmed before display and comparison, so surrounding
/// whitespace is ignored; names must be nonblank and unique within a form.
///
/// [children] is the form body. Field components must be direct children;
/// rotating forms additionally require at least one direct
/// [StatefulFormField] per set. Single, paginated, and rotating forms
/// automatically scroll an active overflowing body. Paginated field sets
/// retain field state across navigation, while vertical scroll starts at
/// the top whenever another field set becomes active before focus-following
/// scroll reveals the active participant.
///
/// [theme], [submitLabel], [structureTheme], [width], and [layout]
/// optionally override the form-level defaults for this set only. [theme]
/// wraps just this set's active body — fields, presentation children, and
/// body actions — while the surrounding form shell, including its
/// navigation and submit chrome, always uses the outer ambient theme.
///
/// The same field set means different things in different containers:
/// in a paginated form it is one retained-state step reached by
/// Back/Next; in a rotating form it is one independent body whose state
/// is discarded on every committed switch.
///
/// ### Required identity and body (`name`, `children`)
///
/// ```dart
/// const FieldSet(
///   name: 'Account',
///   children: [
///     TextInput(label: 'account name'),
///   ],
/// )
/// ```
///
/// ### Per-set ambient color theme (`theme`)
///
/// ```dart
/// FieldSet(
///   name: 'Danger zone',
///   theme: rosePine,
///   children: [
///     ConfirmField(label: 'delete production data'),
///   ],
/// )
/// ```
///
/// ### Per-set submit label (`submitLabel`)
///
/// ```dart
/// const FieldSet(
///   name: 'Confirmation',
///   submitLabel: 'Publish release',
///   children: [
///     ConfirmField(label: 'ready to publish'),
///   ],
/// )
/// ```
///
/// ### Per-set structure and width (`structureTheme`, `width`)
///
/// Use the structure family understood by the containing form:
///
/// ```dart
/// const FieldSet(
///   name: 'Details',
///   width: FormWidth.wide,
///   structureTheme: PaginatedFormStructureTheme.cardShell,
///   children: [
///     TextInput(label: 'project name'),
///   ],
/// )
/// ```
///
/// ### Per-set layout (`layout`)
///
/// ```dart
/// const FieldSet(
///   name: 'Compact details',
///   layout: FormLayout(
///     spacing: 0,
///     padding: EdgeInsets.symmetric(horizontal: 1),
///   ),
///   children: [
///     TextInput(label: 'project name'),
///   ],
/// )
/// ```
///
/// ### Body-owned submit (`ownsSubmitAction`)
///
/// Use this when content inside the body — commonly a `FormSubmitAction` —
/// supplies the submit control for the set. A form-registered `FormReview`
/// with a `submitLabel` is handled by the form automatically and does not
/// need this flag:
///
/// ```dart
/// const FieldSet(
///   name: 'Confirmation',
///   ownsSubmitAction: true,
///   children: [
///     FormSubmitAction(label: 'Publish release'),
///   ],
/// )
/// ```
class FieldSet {
  const FieldSet({
    required this.name,
    required this.children,
    this.theme,
    this.submitLabel,
    this.structureTheme,
    this.width,
    this.layout,
    this.ownsSubmitAction = false,
  });

  /// The visible, unique name of this field set. Names are trimmed before
  /// display and comparison, so surrounding whitespace is ignored.
  final String name;

  /// The field set body: field components in display order plus any
  /// direct presentation components.
  final List<Component> children;

  /// An optional ambient theme applied only to this set's active body.
  final TuiThemeData? theme;

  /// An optional Submit label overriding the form-level default.
  final String? submitLabel;

  /// An optional structural arrangement overriding the form-level
  /// default. Must be a member of the hosting form's structure theme
  /// family — for example a [PaginatedFormStructureTheme] inside a
  /// paginated form.
  final FormStructureTheme? structureTheme;

  /// An optional horizontal extent overriding the form-level default.
  final FormWidth? width;

  /// Optional body and action layout overriding the form-level layout
  /// for this set. In a paginated form, action alignment in an override
  /// is ignored because the shell-wide Back/Next/Submit region must not
  /// jump as field sets change.
  final FormLayout? layout;

  /// Whether this set's body provides its own submit action — for
  /// example a `FormSubmitAction` inside a review screen. When true the
  /// container's shell suppresses its own submit while this set is
  /// active; navigation actions such as Back are unaffected.
  final bool ownsSubmitAction;

  /// Whether [other] carries the same configuration: equal trimmed name,
  /// identical ambient theme, equal overrides, and identical children.
  ///
  /// Children and [theme] compare by identity because components carry no
  /// value equality, so `const` field sets compare equal while a rebuilt
  /// set with changed content compares unequal. Containers use this to
  /// accept equal-but-rebuilt configurations and reject changed ones.
  bool configurationEquals(FieldSet other) {
    if (identical(this, other)) {
      return true;
    }
    return name.trim() == other.name.trim() &&
        identical(theme, other.theme) &&
        submitLabel == other.submitLabel &&
        structureTheme == other.structureTheme &&
        width == other.width &&
        layout == other.layout &&
        ownsSubmitAction == other.ownsSubmitAction &&
        _identicalComponents(children, other.children);
  }

  static bool _identicalComponents(List<Component> a, List<Component> b) {
    if (identical(a, b)) {
      return true;
    }
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (!identical(a[i], b[i])) {
        return false;
      }
    }
    return true;
  }
}

/// Validates that every field set name is nonblank and unique after
/// trimming, returning the trimmed names in order.
///
/// [owner] names the enclosing form type in error messages.
List<String> validateFieldSetNames(List<FieldSet> fieldSets, String owner) {
  final names = <String>[];
  final seen = <String>{};
  for (final fieldSet in fieldSets) {
    final name = fieldSet.name.trim();
    if (name.isEmpty) {
      throw ArgumentError.value(
        fieldSet.name,
        'name',
        '$owner field set names must be nonblank',
      );
    }
    if (!seen.add(name)) {
      throw ArgumentError.value(
        fieldSet.name,
        'name',
        'Duplicate $owner field set name: "$name"',
      );
    }
    names.add(name);
  }
  return names;
}
