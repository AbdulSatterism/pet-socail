# BarkSocial app

Flutter app for Android and iOS. Riverpod, go_router, dio, Socket.IO.

```bash
flutter pub get
flutter run        # the Android emulator reaches the API on this computer by itself
flutter run --dart-define=API_URL=http://<computer-ip>:4000   # a real phone on the same Wi-Fi
```

Checks: `flutter analyze && flutter test`.

After changing a file with `@riverpod`, run `dart run build_runner build`.
After changing `lib/l10n/*.arb`, run `flutter gen-l10n`. The app is in English only for now;
keep every text there so a language can be added later.

```
lib/app              app widget, build-time config
lib/features/core    theme, router, API and socket clients, shared widgets
lib/features/<name>  one folder per feature
lib/l10n             translations
```

Widgets import `package:material_ui/material_ui.dart`; `package:flutter/material.dart` is deprecated.
Files listed under "trip_bank" in `analysis_options.yaml` come from the original starter and are not used.
Fonts in `assets/fonts` are under the SIL Open Font License (texts beside them).
