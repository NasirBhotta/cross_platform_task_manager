# Developer Setup

1. Install Flutter (stable) and platform toolchains.
2. `flutter pub get`
3. Set up Firebase per `firebase-setup.md`.
4. For Android, ensure Android SDK and an emulator/device.
5. For iOS, use Xcode on macOS and configure signing.

Formatting & Lints:
- `flutter format .`
- `flutter analyze`

Pre-commit (optional): install `pre-commit` and add hooks to run format/analyze.