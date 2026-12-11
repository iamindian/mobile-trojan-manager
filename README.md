# mobile-trojan-manager

A Flutter mobile application for managing users of a trojan server through the
[Trojan Web Manager](https://github.com/iamindian/trojan-web-manager) REST API.

## Download

Pre-built Android APKs are attached to each
[GitHub release](https://github.com/iamindian/mobile-trojan-manager/releases)
(latest: **v1.0.0**). Two variants are published per release:

| File | Devices |
| --- | --- |
| `mobile-trojan-manager-<version>-arm64-v8a.apk` | 64-bit ARM (most modern phones) |
| `mobile-trojan-manager-<version>-armeabi-v7a.apk` | 32-bit ARM (older devices) |

Release APKs are debug-signed, so they are intended for personal/self-hosted
use rather than app-store distribution. Minimum Android version is 4.1
(API 16).

## Features

- **Connect** – enter the Trojan Web Manager base URL (including any API
  prefix, e.g. `https://manager.example.com/api`) plus administrator username
  and password. The app talks only to the server's REST API; it never connects
  to MySQL directly. After a successful connection the settings are stored on
  the device and filled in automatically on the next launch.
- **Users** – the full user list is loaded when the tab is first opened. Use
  the search action to filter by keyword; a blank keyword shows all users
  again. Each row shows the username and subscription expiry.
- **User detail** – tap a user to renew the subscription by a number of months
  or reset the user's numeric password, matching the web manager.
- **Add User** – create a new user. Usernames are validated with the same rule
  as the web client (`^[a-zA-Z0-9@_.]+$`, i.e. letters, digits, `@`, `_`, `.`).

## Development

The project targets Flutter `1.5.4-hotfix.2` (Dart 2.x, no null safety) with
Java 8 and Android SDK platform 27/28, as used by the CI workflow.

```sh
flutter pub get
flutter test test/service_test.dart test/settings_test.dart test/validation_test.dart
flutter build apk --release --target-platform android-arm64
```

## Releasing

Pushing a tag of the form `v*` (for example `git tag v1.0.1 && git push origin v1.0.1`)
runs the [Build APK](.github/workflows/apk-build.yml) workflow, which tests the
app, builds both APK variants, and publishes them to a GitHub release with
auto-generated notes. Pushes to `master` build the same APKs as a workflow
artifact without creating a release.
