# Fix Loop mobile client

The Stitch designs are wired to the Fix Loop REST API (`apps/api`) for Android
and Web using the `http` package, Bearer JWTs, and silent refresh-token rotation
on `401`. It uses the included open-licensed Bricolage Grotesque and Atkinson
Hyperlegible Next fonts (`assets/fonts/`) and adapts to the system light/dark
theme.

The mobile client **never** receives database passwords or Supabase credentials.
It talks only to `API_BASE_URL`, and the Spring API is the only component that
holds the Postgres credentials.

Target toolchain: Flutter **3.41.9** / Dart **3.11.5**.

## The API URL is compiled in, not configured at runtime

There is no settings screen and no runtime override. The value is baked in by
`--dart-define`, so **changing the server requires a rebuild**. That is the
point: an installed APK cannot be repointed at a hostile host after the fact.

```sh
cd apps/mobile
cp dart_defines.example.json dart_defines.json   # git-ignored
# edit "API_BASE_URL" to your hosted https API, e.g. https://fixloop-api.onrender.com
```

Rules enforced by `resolveApiBaseUrl()` in `lib/data/http_fix_loop_api.dart`:

| Build | `API_BASE_URL` unset | `API_BASE_URL` = http | `API_BASE_URL` = https |
|---|---|---|---|
| debug / profile | falls back to `http://localhost:8080` | allowed | allowed |
| release | **configuration screen, no network calls** | **refused** | allowed |

The localhost fallback is debug-only on purpose. On a phone `localhost` is the
phone, so a release build with that default fails every request with a network
error and no explanation. Android also blocks cleartext HTTP by default, which
is why release builds require `https`.

## Commands

```sh
flutter pub get
flutter analyze
flutter test

# Web against a local API
flutter run -d chrome --web-port 3000 --dart-define=API_BASE_URL=http://localhost:8080

# Android emulator (10.0.2.2 is the host machine; http is fine in debug)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080

# Release APK for testers
flutter build apk --release --dart-define-from-file=dart_defines.json
# → build/app/outputs/flutter-apk/app-release.apk
```

When running Flutter Web locally against the API, configure
`ALLOWED_WEB_ORIGINS=http://localhost:3000,http://127.0.0.1:3000` in the API
environment (`.env`) so browser CORS requests succeed. Android is not a browser,
so CORS does not apply to the APK.

## Android project

`android/` is generated with `flutter create --platforms=android --org in.edu.bmu`
and then edited:

- `applicationId` / `namespace`: `in.edu.bmu.fixloop`
- `minSdk 24`, `targetSdk 36`, `compileSdk 36`
- launcher icon: `res/mipmap-*/ic_launcher.png` (Fix Loop loop-and-wrench mark)
- `AndroidManifest.xml`: `android.permission.INTERNET` is declared in the **main**
  manifest. Flutter only adds it to the debug/profile manifest automatically, so
  without it a release APK reaches no network at all. Cleartext traffic stays
  disabled.
- Photo picking uses the Android photo picker (`ACTION_GET_CONTENT`), which
  grants per-URI read access and needs no storage permission. `CAMERA` is left
  commented out because the flow only opens the gallery; uncomment it **and**
  request it at runtime if `ImageSource.camera` is added.

Release builds are currently signed with the local debug keystore so testers can
sideload the file. That is fine for a project demo and **not** acceptable for the
Play Store: generate a real keystore, keep it out of Git (`*.jks`,
`key.properties` are already ignored) and add a `signingConfigs` block.

## Tests

`flutter test` injects `FakeFixLoopApi` (`lib/data/fake_fix_loop_api.dart`) and
`FakePhotoPicker` so the UI, routing flow, staff queue, analytics, notifications,
missing-attachment placeholders, dark mode and small-viewport overflow safety run
deterministically without network access.

`test/http_fix_loop_api_test.dart` covers the real client instead: URL
normalisation, request payloads, pagination/model mapping, error `code`/`traceId`
mapping, transport failures and attachment byte pass-through. It uses
`MockClient` from `package:http/testing.dart`, so it needs no server.

The fake is only reachable through dependency injection in tests. `main.dart`
always builds a `HttpFixLoopApi`; there is no silent fallback to fake data in any
build.
