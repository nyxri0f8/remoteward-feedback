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

## 3. UI/UX

**Sources:** Material 3 guidelines, Apple's Human Interface Guidelines, and real report and feedback flows on Mobbin (Muse, DoorDash, Meetup, Noom).

- **Material 3:**
  - Seed-based tonal colour scheme with automatic dark mode.
  - The M3 shape scale (8/16/20/28).
  - Emphasized easing and duration tokens.
  - Shared-axis page transitions.
  - `SegmentedButton`, `ChoiceChip`, and bottom sheets with drag handles.
  - Predictive back on Android 14+.
- **Apple HIG:**
  - Large titles with a short explanation on every step.
  - One task per screen.
  - Primary action pinned at the bottom in the thumb zone.
  - Generous 4-pt spacing.
  - 48–56dp tap targets.
  - Haptics on selection, success and error.
- **Mobbin patterns used:**
  - Category chips: *"What's it related to?"* (Muse, DoorDash).
  - Required details before submitting.
  - An explicit confirmation checkbox (Meetup).
  - A warm, personal thank-you screen (Noom).
  - A segmented progress bar for multi-step forms.
- **Motion:** staggered fade/slide entrance for headers, an elastic check-mark on success, a slow ambient background on login, and a countdown bar before the auto-redirect.
- **Forms:**
  - Validation shows only after the first submit attempt, then updates live.
  - Keyboard type, autofill hints and input formatters are set per field.
  - The keyboard dismisses on scroll.

## 4. Challenges

1. **New plugin APIs.** `google_sign_in` 7 moved to Credential Manager, with `GoogleSignIn.instance.initialize()` and `authenticate()`. `local_auth` 3 replaced `AuthenticationOptions` with named parameters and added `LocalAuthException`. I read the plugin source in the pub cache to use the current APIs correctly instead of outdated tutorials.
2. **MediaStore deletes the temp file it's given.** `media_store_plus.saveFile` removes its input after copying, so the service stages a throwaway copy first. Otherwise the private copy shown in previews would vanish.
3. **`local_auth` needs a `FragmentActivity` and an AppCompat theme.** Without them, BiometricPrompt crashes on older Android, so `MainActivity` extends `FlutterFragmentActivity` and the launch themes use `Theme.AppCompat.DayNight`.
4. **Framework split.** On Flutter 3.47, `dynamic_color` (wallpaper colours) returns a `ColorScheme` from the new `material_ui` package that doesn't match the SDK's type yet. I dropped it for a seeded M3 scheme rather than add a fragile conversion.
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
