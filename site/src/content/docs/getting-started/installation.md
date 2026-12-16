---
title: Install Noctua
description: Add Noctua to a Dart terminal application.
---

Noctua is a Dart package for terminal applications built with [Nocterm](https://pub.dev/packages/nocterm). Install it from [pub.dev](https://pub.dev/packages/noctua) in your application.

## Add the dependency

From your project directory, run:

```sh
dart pub add noctua
```

This adds Noctua to your `pubspec.yaml` and resolves the dependency. Alternatively, add `noctua` under `dependencies` in `pubspec.yaml` and run `dart pub get`.

## Import the library

```dart
import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
```

Use `package:noctua/noctua.dart` for fields, forms, presentation helpers, and submission-pipeline types. The ambient color themes are exposed separately: import `package:noctua/themes.dart` only when you use one of Noctua's provided themes.

```dart
import 'package:noctua/themes.dart';
```

A Noctua form runs inside a normal Nocterm application. For example, import `tokyoNight` from the separate themes library and pass it to `NoctermApp` as the ambient color theme:

```dart
import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
import 'package:noctua/themes.dart';

Future<void> main() async {
  await runApp(
    NoctermApp(
      title: 'Example form',
      theme: tokyoNight,
      child: SingleForm(
        onSuccess: (values) => 'Saved ${values['name']}',
        children: const [
          TextInput(label: 'name'),
        ],
      ),
    ),
  );
}
```

Choose any theme constant directly; Noctua does not use a runtime theme registry. See [Themes](/explanation/themes/) for the certified theme list and form-specific scoping rules. For an example combining ambient colors with per-workflow layout and theme overrides, see the [themed workspace switcher recipe](/recipes/how-to-build-a-themed-workspace-switcher-with-per-workflow-color-and-layout-overrides/).

:::tip[Next step]
Once the dependency is in place, start with [form philosophy](/explanation/forms/) to choose the container that matches the user's work.
:::
