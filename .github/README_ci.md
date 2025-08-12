# CI Notes

- The workflow runs format, analyze, tests and builds debug artifacts.
- To distribute via Firebase App Distribution, add a job using `wzieba/Firebase-Distribution-Github-Action` and set `FIREBASE_TOKEN` secret.
- For TestFlight, prefer Fastlane or Xcode Cloud; add codesigning secrets if building IPA.