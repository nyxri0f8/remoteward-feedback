# Design document

## 1. Goals

The assignment is a feedback collector. The brief asked me to think about **security, production readiness, scalability and infrastructure**, so I treated it as a small production app rather than a demo. That meant a clean layered architecture, every platform dependency behind an interface, tests for the logic, and a UI that feels like a modern shipped app.

## 2. Key decisions

### BLoC owns navigation, not just data
The four post-login screens are a pure function of `FeedbackState.step`. `FeedbackFlow` renders the step with a Material shared-axis transition. The `forward` flag in state picks the direction, so going back animates the other way. Back gestures and the back button dispatch `StepBackRequested`.

Why: the requirement says *"all UI elements must react to BLoC-managed events and state changes."* Driving navigation from state also means:
- the draft survives going back and forth,
- the flow is unit-testable without widgets,
- the Thank You → User Details redirect is just a `FeedbackReset` event.

There are three BLoCs, one per concern:

| BLoC | Responsibility |
|---|---|
| `AuthBloc` | restore session, sign in, enforce device owner, sign out |
| `FeedbackBloc` | draft across steps, validation, media picking, consent, submit |
| `ExportBloc` | collected count, biometric gate, CSV export result |

`FeedbackBloc` and `ExportBloc` are created per signed-in owner, keyed by uid, so no state can leak between sessions.

### Device-owner binding (security)
"Only the authenticated device owner can use the app" needs more than *any* Google login. The first account that signs in is written to a single-row `device_owner` table, enforced with `CHECK (id = 1)`. On later sign-ins, and on cold start, any other uid is signed out immediately with a clear message. Feedback rows store `owner_uid`, and export only reads the current owner's rows.

### Layering and DI
`UI → BLoC → Repository → Service`. Services wrap exactly one plugin each, and `get_it` wires them in one composition root (`core/di/injection.dart`).
- **Repositories** hold business rules: owner binding, copying media into Downloads, the CSV pipeline.
- **Services** hold only I/O.
- `DatabaseService` is the only class that touches SQL.

It takes an injectable `DatabaseFactory`, so tests run against real SQLite in memory through `sqflite_common_ffi`.

### Data model
`device_owner (1 row)`, `feedback`, and `media (FK → feedback, ON DELETE CASCADE)`, with indexes on `owner_uid` and `feedback_id`. A feedback entry and its media rows are inserted in **one transaction**, so a crash can't leave orphan rows. A `severity` column was added after looking at real report flows (see §4).

### Scoped storage
Media and the CSV go to `Download/RemoteWardFeedback/` (media in `/media`) through **MediaStore** (`media_store_plus`), so the app needs **no storage permission on Android 10+**. Picked files are first copied into app-private storage with random UUID names, which stops the picker cache from being cleared under us and keeps user data out of file names. The public copy goes to Downloads, and that path is what the CSV links to.

### Export security
- Export always requires `local_auth` with `biometricOnly: false`, so fingerprint, face, PIN or password all work, as the brief says.
- If the phone has **no screen lock at all**, export is refused rather than silently allowed.
- **CSV injection:** a cell beginning with `= + - @ \t \r` is prefixed with `'`, following OWASP guidance, so a malicious description can't run as a formula in Excel or Sheets.
- `allowBackup="false"`: collected personal data doesn't silently leave the device through cloud backup.

### Privacy and consent
The media step has a required checkbox: *"The reporter agreed to share these details and attachments."* The BLoC enforces it as well as the button, and a test covers it. Since the app stores third parties' names, emails, phone numbers and media, recording consent is the right default, in line with India's DPDP Act.

## 3. UI/UX: the "Vault" design

The first build used stock Material 3 widgets and looked generic. I rebuilt the UI in a **true-black, fintech-style "Vault" direction** (in the spirit of Revolut / Apple Wallet), because a bug-report tool should feel precise and trustworthy, not like a form template.

**Sources:** Apple's Human Interface Guidelines (grouped inset lists, large titles, system colours), Material 3 (motion tokens, shared-axis transitions, predictive back), and report flows on Mobbin (Muse, DoorDash, Meetup, Noom).

- **Design system (`core/theme/app_theme.dart`, `ui/widgets/common.dart`):**
  - Pure black `#000` background with iOS-style elevated greys (`#1C1C1E`, `#2C2C2E`), hairline separators and a single periwinkle accent; semantic green/orange/red/yellow for status and severity.
  - Tight, oversized display type (40/34pt, negative tracking) for large titles.
  - Reusable primitives: `Group` (inset grouped list), `FieldRow` (label + borderless input in one row), `PickerRow` + `showPicker` (bottom-sheet pickers instead of dropdowns/chips), `PillButton`, `CircleButton`, `SweepRing` (animated progress ring), `StepSegments`, `BottomBar` with a fade-out gradient.
- **Screens:**
  - Login: three concentric animated rings, a two-line headline, a feature list and a white "Continue with Google" pill.
  - Header: round back button, a live **"N reports" chip** that opens the export sheet, and an account avatar (sign-out sheet). Segmented step indicator below.
  - Issue: Category, Severity and **Device** are picker rows (bottom sheets with icons and descriptions); "Another device" reveals a free-text field. Title + description with a live counter.
  - Media: circular quick actions (Gallery, Camera, Video, Record), a thumbnail grid, a review list and an iOS-style consent switch.
  - Thank you: ring-and-check animation, a big **ticket number**, summary list and a "New report · 5s" countdown pill.
  - Export: a bottom sheet with a ring showing the report count that turns green on success or red/lock on failure; fingerprint-gated "Verify and export".
- **Motion:** shared-axis horizontal transitions driven by BLoC state (direction aware), spring-scaled check marks, staggered fade/slide entrances, a scale-on-press for every tappable, and haptics on selection, success and error.
- **Accessibility:** 44–58dp targets, tooltips on icon buttons, high-contrast text on black, and validation messages inline under each field.

## 4. Challenges

1. **New plugin APIs.** `google_sign_in` 7 moved to Credential Manager, with `GoogleSignIn.instance.initialize()` and `authenticate()`. `local_auth` 3 replaced `AuthenticationOptions` with named parameters and added `LocalAuthException`. I read the plugin source in the pub cache to use the current APIs correctly instead of outdated tutorials.
2. **MediaStore deletes the temp file it's given.** `media_store_plus.saveFile` removes its input after copying, so the service stages a throwaway copy first. Otherwise the private copy shown in previews would vanish.
3. **`local_auth` needs a `FragmentActivity` and an AppCompat theme.** Without them, BiometricPrompt crashes on older Android, so `MainActivity` extends `FlutterFragmentActivity` and the launch themes use `Theme.AppCompat.DayNight`.
4. **Framework split.** On Flutter 3.47, `dynamic_color` (wallpaper colours) returns a `ColorScheme` from the new `material_ui` package that doesn't match the SDK's type yet. I dropped it for a fixed hand-tuned palette (the Vault design) rather than add a fragile conversion.
5. **Gradle on AGP 9.** `media_store_plus` still compiles against android-33, which current AndroidX (`fragment` 1.7, `window` 1.2) rejects. The root `build.gradle.kts` raises every plugin module to API 36 via `androidComponents.finalizeDsl`, the AGP 9-safe hook, since `afterEvaluate` is no longer allowed. Kotlin incremental compilation is turned off because the project and the pub cache live on different Windows drives, which corrupts Kotlin's incremental caches.
6. **Release builds.** R8 is on for release, with ProGuard keep-rules for the GSON reflection that `media_store_plus` uses.

## 5. Testing

`flutter test` runs 17 tests:
- **Validators:** edge cases.
- **CSV:** header order, one row per entry, BOM, injection sanitising.
- **DatabaseService** on real in-memory SQLite: the one-owner constraint, a transaction with media, filtering by owner, counts.
- **AuthBloc:** session restore, a non-owner rejected, a cancelled sign-in shows no error.
- **FeedbackBloc:** validation errors, forward/back navigation, the media cap, consent required, submit → thank-you → reset.
- **ExportBloc:** a failed biometric never exports; a success path exports.

## 6. With more time

- **Encryption at rest:** SQLCipher (`sqflite_sqlcipher`) with a key in Android Keystore, plus encrypted media.
- **Sync:** optional upload of queued entries to Firestore or Supabase with retry and conflict handling. Media to Cloud Storage via resumable uploads. A per-entry status (pending/synced).
- **Owner management:** a biometric-protected "transfer ownership / wipe device" flow, plus an admin allow-list via Firebase custom claims instead of first-come binding.
- **Richer media:** video thumbnails (`video_thumbnail`), an in-app viewer, image compression and EXIF/location stripping before saving.
- **Export options:** date-range filters, a ZIP with media alongside the CSV, and a share sheet.
- **Quality:** golden tests for screens, integration tests on Firebase Test Lab, Crashlytics, and CI (analyze, test, build) on every PR with GitHub Actions.
- **Accessibility and i18n:** a TalkBack audit, larger-font layouts, and `intl` ARB translations (Tamil and Hindi first).
- **Drafts:** autosave the in-progress entry so an interruption doesn't lose it.
