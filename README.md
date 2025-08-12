# TaskManager

Cross-platform Flutter app (Android + iOS) with Firebase backend. Offline-first tasks with real-time sync, push notifications, and media attachments.

## Setup
- Flutter stable (3.32+). Install and run `flutter doctor`.
- Create Firebase project. Enable Auth (Email/Password, Google), Firestore, Storage, Messaging, Analytics, Crashlytics.
- Android: place `android/app/google-services.json`.
- iOS: add `ios/Runner/GoogleService-Info.plist`.
- Apply Firestore rules from `firestore.rules`.

## Run
```
flutter pub get
flutter run
```

## Build
- Android release: `flutter build apk --release`
- iOS release: `flutter build ipa` (configure signing)

## Architecture
- MVVM + BLoC
- `lib/models`, `lib/repositories`, `lib/services`, `lib/blocs`, `lib/viewmodels`, `lib/views`, `lib/di`, `lib/utils`, `lib/routes`

## Firebase setup
See `firebase-setup.md` for step-by-step details.

## CI/CD
See `.github/workflows/ci.yml`. Provide `FIREBASE_TOKEN` and Apple signing secrets for distribution.

## Tests
```
flutter test
```

## Extra: sample Task snippet
```
class Task {
  final String id;
  final String title;
  final String description;
  final DateTime createdAt;
  final DateTime? dueDate;
  final bool isCompleted;
  final int priority;
  final List<String> labels;
  final List<Attachment> attachments;
  final DateTime? reminderAt;

  Task({ required this.id, required this.title, required this.description, required this.createdAt, this.dueDate, this.isCompleted = false, this.priority = 2, this.labels = const [], this.attachments = const [], this.reminderAt });
}
```
