# AI Scanner

A Flutter app that identifies and classifies objects from the camera using
Google Gemini through **Firebase AI Logic**.

## Setup after cloning

The Firebase config files are **not** in the repo (they contain the Firebase
API key and are listed in `.gitignore`). Generate them before building:

```bash
# 1. Install the tools (one time)
npm install -g firebase-tools
dart pub global activate flutterfire_cli

# 2. Log in and generate the config files
firebase login
flutterfire configure --project=ai-scanner-45548 --platforms=android,ios \
  --android-package-name=com.seraphic.aiscanner \
  --ios-bundle-id=com.seraphic.aiscanner

# 3. Run
flutter pub get
flutter run
```

This creates `lib/firebase_options.dart`, `android/app/google-services.json`
and `ios/Runner/GoogleService-Info.plist`.

### App Check debug token

Debug builds use the App Check debug provider. On the first run a token is
printed in the logs (`Firebase App Check debug token: ...`). Add it in the
Firebase console under **App Check → Apps → ⋮ → Manage debug tokens**,
otherwise AI requests are rejected with "App attestation failed".

## Project structure

```
lib/
├── core/
│   ├── config/ai_config.dart          # model name and AI settings
│   ├── firebase/firebase_bootstrap.dart # Firebase + App Check setup
│   └── theme/app_theme.dart           # colors and component styles
└── features/scanner/
    ├── models/                        # typed AI results
    ├── services/                      # camera + Gemini (no UI code)
    ├── widgets/                       # reusable UI pieces
    └── screens/                       # camera and results screens
```
