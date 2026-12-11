import 'dart:io';

import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:zema/zema.dart';

import 'submission_session.dart';

const registrationLanguages = <String>[
  'english',
  'spanish',
  'french',
  'german',
];
const registrationThemes = <String>['light', 'dark', 'system'];
const registrationTimezones = <String>[
  'UTC',
  'America/New_York',
  'Europe/London',
  'Asia/Tokyo',
];

/// The ambient color themes offered by the example's second CLI argument.
///
/// This is demonstration wiring only: the [PaginatedFormStructureTheme]
/// selects the layout while the ambient [TuiThemeData] decides the semantic
/// colors that structure consumes.
const registrationColorThemes = <({String name, TuiThemeData data})>[
  (name: 'dark', data: TuiThemeData.dark),
  (name: 'light', data: TuiThemeData.light),
  (name: 'nord', data: TuiThemeData.nord),
  (name: 'dracula', data: TuiThemeData.dracula),
  (name: 'catppuccinMocha', data: TuiThemeData.catppuccinMocha),
  (name: 'gruvboxDark', data: TuiThemeData.gruvboxDark),
];

/// Returns the ambient color theme named [name], or null when [name] does not
/// match one of [registrationColorThemes].
TuiThemeData? registrationColorThemeForName(String name) {
  for (final entry in registrationColorThemes) {
    if (entry.name == name) {
      return entry.data;
    }
  }
  return null;
}

/// Builds the registration example app. [structureTheme] selects the
/// [PaginatedForm] layout; [colorTheme] selects the ambient palette and
/// defaults to [TuiThemeData.dark].
NoctermApp buildRegistrationApp({
  required void Function(Registration registration) onRegister,
  PaginatedFormStructureTheme structureTheme =
      PaginatedFormStructureTheme.minimal,
  TuiThemeData colorTheme = TuiThemeData.dark,
}) {
  return NoctermApp(
    title: 'Registration example',
    theme: colorTheme,
    child: RegistrationFormExample(
      onRegister: onRegister,
      structureTheme: structureTheme,
    ),
  );
}

Future<void> main(List<String> args) async {
  final structureName = args.isEmpty ? 'minimal' : args[0];
  final colorThemeName = args.length < 2 ? 'dark' : args[1];

  PaginatedFormStructureTheme? structureTheme;
  for (final value in PaginatedFormStructureTheme.values) {
    if (value.name == structureName) {
      structureTheme = value;
    }
  }

  final colorTheme = registrationColorThemeForName(colorThemeName);

  if (structureTheme == null || colorTheme == null) {
    stderr.writeln(
      'Usage: dart run example/registration_example.dart '
      '[cardShell|minimal|summaryAside|stepperHeader|modalFrame|inverseBands] '
      '[dark|light|nord|dracula|catppuccinMocha|gruvboxDark]',
    );
    exitCode = 64;
    return;
  }

  await runApp(
    buildRegistrationApp(
      structureTheme: structureTheme,
      colorTheme: colorTheme,
      onRegister: (_) {},
    ),
  );
}

final class Registration {
  const Registration({
    required this.username,
    required this.email,
    required this.password,
    required this.preferredLanguage,
    required this.preferredTheme,
    required this.timezone,
    this.profilePicturePath,
    this.biography,
    this.websiteUrl,
  });

  final String username;
  final String email;
  final String password;
  final String preferredLanguage;
  final String preferredTheme;
  final String timezone;
  final String? profilePicturePath;
  final String? biography;
  final String? websiteUrl;

  Map<String, Object?> toDisplayMap() {
    return {
      'username': username,
      'email': email,
      'password': '••••••••',
      'preferred language': preferredLanguage,
      'preferred theme': preferredTheme,
      'timezone': timezone,
      'profile picture': profilePicturePath,
      'biography': biography,
      'website url': websiteUrl,
    };
  }
}

final registrationSchema = z
    .object({
      'username': z
          .string()
          .trim()
          .min(3)
          .max(32)
          .refine(
            RegExp(r'^[A-Za-z0-9_-]+$').hasMatch,
            message: 'Username may only use letters, numbers, underscores, and hyphens.',
            code: 'invalid_username_format',
          ),
      'email': z.string().trim().email(message: 'Enter a valid email address.'),
      'password': z.string().min(8).max(128),
      'confirm password': z.string().min(1, message: 'Confirm the password.'),
      'preferred language': z.string().oneOf(registrationLanguages),
      'preferred theme': z.string().oneOf(registrationThemes),
      'timezone': z.string().oneOf(registrationTimezones),
      'profile picture': z.string().trim().min(1).optional(),
      'biography': z
          .string()
          .trim()
          .max(500, message: 'Biography must be at most 500 characters.')
          .optional(),
      'website url': z.string().trim().url().optional(),
    })
    .superRefine((values, context) {
      final issues = <ZemaIssue>[];
      if (values['password'] != values['confirm password']) {
        issues.add(
          ZemaIssue(
            code: 'passwords_mismatch',
            message: 'Password and confirmation must match.',
            path: const ['confirm password'],
          ),
        );
      }
      return issues.isEmpty ? null : issues;
    })
    .transform(
      (map) => Registration(
        username: map['username'] as String,
        email: map['email'] as String,
        password: map['password'] as String,
        preferredLanguage: map['preferred language'] as String,
        preferredTheme: map['preferred theme'] as String,
        timezone: map['timezone'] as String,
        profilePicturePath: map['profile picture'] as String?,
        biography: map['biography'] as String?,
        websiteUrl: map['website url'] as String?,
      ),
    );

ZemaResult<Registration> validateRegistrationSubmission(
  Map<String, Object?> values,
) {
  return registrationSchema.safeParse(normalizeRegistrationSubmission(values));
}

Map<String, Object?> normalizeRegistrationSubmission(
  Map<String, Object?> values,
) {
  final normalized = Map<String, Object?>.of(values);
  for (final label in const ['profile picture', 'biography', 'website url']) {
    final value = normalized[label];
    if (value is FilePathValue) {
      normalized[label] = value.path.trim().isEmpty ? null : value.path;
    } else if (value is String && value.trim().isEmpty) {
      normalized[label] = null;
    }
  }
  return normalized;
}

class RegistrationFormExample extends StatefulComponent {
  const RegistrationFormExample({
    super.key,
    required this.onRegister,
    this.onValidationFailure,
    this.structureTheme = PaginatedFormStructureTheme.minimal,
  });

  final void Function(Registration registration) onRegister;
  final void Function(List<ZemaIssue> issues)? onValidationFailure;
  final PaginatedFormStructureTheme structureTheme;

  @override
  State<RegistrationFormExample> createState() =>
      _RegistrationFormExampleState();
}

class _RegistrationFormExampleState extends State<RegistrationFormExample> {
  final _controller = FormController();

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Registration example',
            style: TextStyle(color: theme.primary, fontWeight: FontWeight.bold),
          ),
          Text(
            'Answers remain editable while paging. Zema validation runs when Register is activated.',
            style: TextStyle(color: theme.outline),
          ),
          Expanded(
            child:
                SubmissionWorkflow<
                  Map<String, Object?>,
                  Registration,
                  Registration
                >(
                  formController: _controller,
                  validate: (values) {
                    final result = validateRegistrationSubmission(values);
                    switch (result) {
                      case ZemaSuccess<Registration>(value: final registration):
                        return ValidationSuccess(registration);
                      case ZemaFailure<Registration>(errors: final errors):
                        component.onValidationFailure?.call(errors);
                        return ValidationFailure([
                          for (final error in errors)
                            ValidationIssue(
                              path: [error.pathString],
                              message: error.message,
                              code: error.code,
                            ),
                        ]);
                    }
                  },
                  operation: (registration) {
                    component.onRegister(registration);
                    return registration;
                  },
                  statusBuilder: (context, state, workflow, formController) =>
                      ValidationSummary(
                        issues: state.validationIssues,
                        formController: formController,
                        title: 'Correct the registration answers:',
                      ),
                  successBuilder: (context, registration, reset) =>
                      SubmissionResultScreen(
                        title: 'Registration accepted',
                        values: registration.toDisplayMap(),
                      ),
                  builder: (submit, formController, isBusy) => PaginatedForm(
                    controller: formController,
                    structureTheme: component.structureTheme,
                    onSubmit: submit,
                    submitLabel: 'Register',
                    fieldSets: [
                      FieldSet(
                        name: 'Account Information',
                        children: const [
                          TextInput(
                            label: 'username',
                            placeholder: 'ada_lovelace',
                            width: 42,
                          ),
                          TextInput(
                            label: 'email',
                            placeholder: 'ada@example.com',
                            width: 42,
                          ),
                        ],
                      ),
                      FieldSet(
                        name: 'Security',
                        children: const [
                          RevealablePasswordInput(label: 'password'),
                          RevealablePasswordInput(label: 'confirm password'),
                        ],
                      ),
                      FieldSet(
                        name: 'Preferences',
                        children: [
                          RadioList<String>(
                            label: 'preferred language',
                            options: const [
                              ChoiceOption(value: 'english', label: 'English'),
                              ChoiceOption(value: 'spanish', label: 'Spanish'),
                              ChoiceOption(value: 'french', label: 'French'),
                              ChoiceOption(value: 'german', label: 'German'),
                            ],
                          ),
                          RadioList<String>(
                            label: 'preferred theme',
                            horizontal: true,
                            options: const [
                              ChoiceOption(value: 'light', label: 'Light'),
                              ChoiceOption(value: 'dark', label: 'Dark'),
                              ChoiceOption(value: 'system', label: 'System'),
                            ],
                          ),
                          RadioList<String>(
                            label: 'timezone',
                            options: const [
                              ChoiceOption(value: 'UTC', label: 'UTC'),
                              ChoiceOption(
                                value: 'America/New_York',
                                label: 'America/New_York',
                              ),
                              ChoiceOption(
                                value: 'Europe/London',
                                label: 'Europe/London',
                              ),
                              ChoiceOption(
                                value: 'Asia/Tokyo',
                                label: 'Asia/Tokyo',
                              ),
                            ],
                          ),
                        ],
                      ),
                      const FieldSet(
                        name: 'Profile Information',
                        children: [
                          SingleFilePickerField(
                            label: 'profile picture',
                            selectionKind: FileSelectionKind.file,
                            width: 42,
                          ),
                          MultilineTextInput(
                            label: 'biography',
                            placeholder: 'A short optional biography',
                            width: 48,
                            maxLines: 3,
                          ),
                          TextInput(
                            label: 'website url',
                            placeholder: 'https://example.com',
                            width: 42,
                          ),
                        ],
                      ),
                      FieldSet(
                        name: 'Review & Confirmation',
                        children: [FormReview(controller: _controller)],
                      ),
                    ],
                  ),
                ),
          ),
        ],
      ),
    );
  }
}

class RevealablePasswordInput extends StatefulFormField {
  const RevealablePasswordInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    this.initialValue = '',
    this.placeholder,
    this.width = 42,
  });

  final String initialValue;
  final String? placeholder;
  final double width;

  @override
  State<RevealablePasswordInput> createState() =>
      RevealablePasswordInputState();
}

class RevealablePasswordInputState
    extends FormFieldState<RevealablePasswordInput> {
  late final TextEditingController _controller = TextEditingController(
    text: component.initialValue,
  );
  var _visible = false;

  String get text => _controller.text;
  bool get visible => _visible;

  @override
  Object? readValue() => text;

  @override
  String get controlKind => 'password';

  @override
  bool get sensitive => true;

  @override
  List<FormKeyHelp> get keyHelp => const [
    FormKeyHelp(key: 'Ctrl+R', description: 'show or hide the password'),
    FormKeyHelp(key: 'printable keys', description: 'insert text'),
    FormKeyHelp(key: 'Backspace', description: 'delete text'),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _handleEditorKey(KeyboardEvent event) {
    if (event.matches(LogicalKey.keyR, ctrl: true)) {
      setState(() => _visible = !_visible);
      return true;
    }
    if (event.logicalKey == LogicalKey.enter &&
        !event.isShiftPressed &&
        !event.isControlPressed &&
        !event.isAltPressed) {
      return true;
    }
    return false;
  }

  bool _rejectPasteContainingNewline(String pastedText) {
    return pastedText.contains('\n') || pastedText.contains('\r');
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final focused = isFocused;
    return FieldShell(
      label: component.label,
      focused: focused,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            focused: focused,
            obscureText: !_visible,
            maxLines: 1,
            width: component.width,
            placeholder: component.placeholder,
            placeholderStyle: TextStyle(color: theme.outline),
            style: TextStyle(color: theme.onSurface),
            cursorColor: theme.primary,
            selectionColor: theme.selectionColor,
            onChanged: (_) => setState(() {}),
            onKeyEvent: _handleEditorKey,
            onPaste: _rejectPasteContainingNewline,
            decoration: InputDecoration(
              border: BoxBorder.all(
                color: theme.outlineVariant,
                style: BoxBorderStyle.rounded,
              ),
              focusedBorder: BoxBorder.all(
                color: theme.primary,
                style: BoxBorderStyle.bold,
              ),
              fillColor: focused ? theme.selectionColor : theme.surface,
              contentPadding: const EdgeInsets.symmetric(horizontal: 1),
            ),
          ),
          Text(
            _visible
                ? 'visible — Ctrl+R hides the password'
                : 'hidden — Ctrl+R shows the password',
            style: TextStyle(color: theme.outline),
          ),
        ],
      ),
    );
  }
}
