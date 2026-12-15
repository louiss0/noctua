---
title: Install Noctua
description: Add Noctua to a Dart terminal application.
---

Noctua is a Dart package for terminal applications built with [Nocterm](https://pub.dev/packages/nocterm). It is currently installed from the GitHub repository rather than from pub.dev.

## Add the dependency

Add Noctua to `pubspec.yaml`:

```yaml
dependencies:
  noctua:
    git:
      url: https://github.com/louiss0/noctua.git
```

Then resolve dependencies:

```sh
dart pub get
```

## Import the library

```dart
import 'package:nocterm/nocterm.dart';
import 'package:noctua/noctua.dart';
```

Use `package:noctua/noctua.dart` for fields, forms, presentation helpers, and submission-pipeline types. Use the separate themes library only when selecting one of Noctua's ambient color themes:

```dart
import 'package:noctua/themes.dart';
```

A Noctua form runs inside a normal Nocterm application:

```dart
Future<void> main() async {
  await runApp(
    NoctermApp(
      title: 'Example form',
      child: SingleForm(
        onSuccess: (values) => null,
        children: const [
          TextInput(label: 'name'),
        ],
      ),
    ),
  );
}
```

:::tip[Next step]
Once the dependency is in place, start with [form philosophy](/explanation/forms/) to choose the container that matches the user's work.
:::
