# Source-Code/

The Flutter application lives here. All `flutter` commands run from this folder.

```powershell
cd Source-Code
flutter pub get
flutter run -d chrome --web-port=8080
flutter run            # Android device / emulator
flutter build apk --release
```

## Firebase Authentication

Stocka uses Firebase Authentication with email and password. Enable the
Email/Password provider in Firebase Console and register the app platforms you
intend to run. The dashboard stays locked until Firebase initializes and a user
signs in. Without configuration, the app displays the sign-in screen but does
not accept credentials.

For Chrome, pass the Firebase Web app's client configuration when running:

```powershell
flutter run -d chrome --web-port=8080 `
  --dart-define=FIREBASE_PROJECT_ID=<project-id> `
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=<sender-id> `
  --dart-define=FIREBASE_WEB_API_KEY=<web-api-key> `
  --dart-define=FIREBASE_WEB_APP_ID=<web-app-id> `
  --dart-define=FIREBASE_AUTH_DOMAIN=<project-id>.firebaseapp.com `
  --dart-define=FIREBASE_STORAGE_BUCKET=<project-id>.firebasestorage.app
```

For Android, also provide `FIREBASE_ANDROID_API_KEY` and
`FIREBASE_ANDROID_APP_ID`. For iOS, provide `FIREBASE_IOS_API_KEY`,
`FIREBASE_IOS_APP_ID`, and `FIREBASE_IOS_BUNDLE_ID`. Firebase client
configuration is not a service-account credential; never include service
account JSON files or private keys in the app.

## Starting a new project here

If this folder is empty, scaffold the app in place:

```powershell
flutter create . --project-name <your_app> --org com.example --platforms=android,web
```

