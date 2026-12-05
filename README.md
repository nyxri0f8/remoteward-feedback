<p align="center"><img src="docs/banner.png" alt="Feedback Collector: every bug, filed properly" width="100%"></p>

# Feedback Collector (Flutter)

<p align="center">
  <a href="https://github.com/nyxri0f8/remoteward-feedback/releases/tag/v1.0.1"><b>Download the APK (v1.0.1)</b></a> ·
  <a href="#demo-video"><b>Watch the demo</b></a> ·
  <a href="DESIGN.md"><b>Read the design doc</b></a>
</p>

An offline-first Flutter app that lets the **device owner** sign in with Google, collect structured bug reports from users (reporter details, issue, severity, screenshots and videos), and export everything as a **biometric-protected CSV** to the phone's Downloads folder.

Built for the RemoteWard Flutter internship assignment. Design decisions, challenges and future improvements are in **[DESIGN.md](DESIGN.md)**.

| | |
|---|---|
| State management | `flutter_bloc` (3 BLoCs; navigation is driven by BLoC state) |
| Auth | Google Sign-In → Firebase Authentication, plus device-owner binding |
| Persistence | `sqflite` behind a dedicated `DatabaseService` |
| DI | `get_it` (single composition root) |
| Storage | Android **MediaStore** (scoped storage) → `Download/RemoteWardFeedback/` |
| Export security | `local_auth` (fingerprint / face / PIN / password) |
| Design | "Vault" true-black design system (Apple HIG grouped lists + M3 motion), haptics |
| Tests | 18 unit and BLoC tests (`flutter test`) |

## Demo video

[![Watch the 6-minute walkthrough](docs/demo-thumb.png)](https://github.com/nyxri0f8/remoteward-feedback/releases/download/v1.0.1/RemoteWard_Feedback_App_Demo.mp4)

A 6¾-minute walkthrough: the app running on a Pixel 7, then the architecture, security and scaling plan. Subtitles are burned in; an `.srt` is attached to the [v1.0.1 release](https://github.com/nyxri0f8/remoteward-feedback/releases/tag/v1.0.1) too.

## App flow

```mermaid
flowchart TD
    A([App opens]) --> B[Google Sign-In]
    B --> C{Device owner<br/>already bound?}
    C -- no --> D[Bind this account<br/>as the owner]
    C -- "yes, same account" --> E
    C -- "yes, other account" --> X[Rejected and<br/>signed out]
    X --> B
    D --> E[1 · User details<br/>name · email · phone]
    E --> F[2 · The bug<br/>category · severity · device<br/>title · description]
    F --> G[3 · Proof<br/>up to 10 photos or videos<br/>review + consent]
    G --> H[(SQLite<br/>one transaction)]
    H --> I[4 · Thank you<br/>ticket number]
    I -- "auto-return after 5 s" --> E
```

1. **Google Login:** the first account to sign in becomes the device owner. Any other Google account is rejected and signed out.
2. **User Details:** name, email and contact, validated inline.
3. **Bug Description:** a quick-pick category, a severity picker (Low/Medium/High/Critical), **the device where the issue happened** (this phone, auto-detected, or another device typed in), a title and a detailed description.
4. **Media Collection:** pick screenshots or photos, take a photo, or pick or record a video (up to 10 files). There's a review list and a required consent switch.
5. **Thank You:** an animated confirmation with a ticket number and a 5-second countdown, then it goes back to User Details for the next entry.

## Export flow

```mermaid
flowchart TD
    A[Owner taps the<br/>report counter] --> B{Screen lock<br/>set up?}
    B -- no --> R[Export refused]
    B -- yes --> C[System biometric prompt<br/>fingerprint, or device PIN]
    C -- failed or cancelled --> D[Export cancelled]
    C -- verified --> E[Read every report<br/>for this owner]
    E --> F[Escape formula cells<br/>CSV-injection safe]
    F --> G[Write via MediaStore<br/>Download/RemoteWardFeedback/]
    G --> H([Exported])
```

## CSV format

`Device Owner | User Details | Bug/Issue | User Device | Description and Media Links`

- Saved as `Download/RemoteWardFeedback/feedback_YYYYMMDD_HHMMSS.csv`.
- Media is saved under `Download/RemoteWardFeedback/media/`, and the CSV links to those paths.
- UTF-8 BOM so Excel opens it correctly. Cells are protected against formula injection.

## Architecture

```
lib/
├── main.dart                 Firebase init + DI + runApp
├── app.dart                  Theme + AuthGate (routes on AuthState)
├── core/
│   ├── di/injection.dart     get_it composition root
│   ├── theme/app_theme.dart  Vault tokens: colour, type, radii, spacing, motion
│   └── validators.dart       Pure validators shared by UI and BLoC
├── data/
│   ├── models/               DeviceOwner, UserDetails, FeedbackEntry, MediaAttachment
│   ├── services/             DatabaseService, AuthService, Biometric / DeviceInfo /
│   │                         PublicStorage (MediaStore) / MediaPicker, CsvExportService
│   └── repositories/         AuthRepository, FeedbackRepository, ExportRepository
├── blocs/
│   ├── auth/                 sign-in, owner binding, sign-out
│   ├── feedback/             multi-step draft + step navigation + submit
│   └── export/               biometric gate → CSV export
└── ui/
    ├── screens/              login, details, issue, media, thank-you, flow, export sheet
    └── widgets/              StepHeader, StepProgress, BottomCta, snackbars
```

```mermaid
flowchart TB
    subgraph UI[UI layer]
      direction LR
      S[Screens and widgets]
    end
    subgraph BL[BLoC layer: all state lives here]
      direction LR
      AB[AuthBloc] ~~~ FB[FeedbackBloc] ~~~ EB[ExportBloc]
    end
    subgraph RP[Repository layer: the workflows]
      direction LR
      AR[AuthRepository] ~~~ FR[FeedbackRepository] ~~~ ER[ExportRepository]
    end
    subgraph SV[Service layer: one plugin each, behind an interface]
      direction LR
      AS[AuthService<br/>Firebase + Google] ~~~ DB[DatabaseService<br/>SQLite] ~~~ BS[BiometricService] ~~~ PS[PublicStorageService<br/>MediaStore] ~~~ MORE[MediaPicker · DeviceInfo<br/>CsvExport services]
    end
    UI -- "events down, state up" --> BL
    BL --> RP
    RP --> SV
```

Layers only depend downwards: **UI → BLoC → Repository → Service**. Every platform plugin sits behind an interface (`AuthService`, `BiometricService`, `PublicStorageService`, `MediaPickerService`, `DeviceInfoService`), so BLoCs are unit-tested with mocks.

## Setup

Requirements: Flutter 3.38+ (built on 3.47) and an Android device on Android 7.0 or later (API 24+).

```bash
git clone https://github.com/nyxri0f8/remoteward-feedback
cd remoteward-feedback
flutter pub get
```

### Firebase setup (one time, about 5 minutes)

1. Create a project in the [Firebase console](https://console.firebase.google.com). Under **Authentication → Sign-in method**, enable **Google**.
2. Link the app:
   ```bash
   npm i -g firebase-tools
   dart pub global activate flutterfire_cli
   firebase login
   flutterfire configure --platforms=android
   ```
   This creates `lib/firebase_options.dart` and `android/app/google-services.json`. Both are **git-ignored** on purpose: client config stays out of the public repo. To only run the tests, `cp lib/firebase_options.example.dart lib/firebase_options.dart` is enough.
3. Add your debug SHA-1 to the Android app in Firebase (Project settings → Your apps). Get it with `cd android && ./gradlew signingReport`, then download `google-services.json` again.

### Run

```bash
flutter run            # on a connected Android phone
flutter test           # 18 unit + BLoC tests
flutter build apk      # release APK (R8 minified)
```

## Notes

- **Permissions:** Camera and microphone are requested only when you record. Writing to Downloads uses MediaStore, which needs no storage permission on Android 10 and later.
- **Privacy:** all data stays on the device. `allowBackup` is off, so collected personal data doesn't leak into cloud backups.
