# Firebase Setup

1. Create a Firebase project.
2. Add iOS and Android apps.
3. Enable providers in Authentication: Email/Password and Google.
4. Firestore: create in Native mode. Create composite indexes as needed.
5. Storage: keep default bucket.
6. Cloud Messaging: enable, generate APNs key and upload for iOS.
7. Download config files:
   - `google-services.json` -> `android/app/`
   - `GoogleService-Info.plist` -> `ios/Runner/`
8. Apply security rules:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
      match /tasks/{taskId} {
        allow read, write: if request.auth != null && request.auth.uid == userId;
      }
    }
  }
}
```

9. Android: update `AndroidManifest.xml` permissions, add Firebase Messaging config.
10. iOS: add usage descriptions to `Info.plist`, enable Push Notifications and Background Modes.