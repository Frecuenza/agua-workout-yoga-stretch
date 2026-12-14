# Workout Yoga Stretch

**A flexible workout planner, interval timer, and voice-guided routine companion for yoga, stretching, strength training, mobility, and any time- or repetition-based exercise — built with Flutter for Android and Web.**

Workout Yoga Stretch lets you create your own routines, combine them into workouts, organize them into reusable plans, and follow along with a full-screen player, audio cues, and hands-free voice coaching. Everything is stored locally on your device: no account, no backend, no ads, and no tracking.

![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white)
![Android](https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&logoColor=white)
![Web](https://img.shields.io/badge/Web-Chrome-4285F4?logo=googlechrome&logoColor=white)
![Local-first](https://img.shields.io/badge/Local--first-offline--ready-6B8E5A)

## Features

- **Works for any discipline**: yoga, stretching, mobility, strength training, calisthenics, cardio, physical therapy exercises, and more. Routines can be **time-based**, **repetition-based**, or a mix of both in their step-by-step instructions.
- **Routine builder**: create and edit routines with a name, image URL, Markdown description, and numbered instructions. Each step is defined by either **duration in seconds** or **repetitions** — never both in the same step. Steps can be reordered and removed, and totals are calculated automatically.
- **Workout builder**: group routines into workouts, reorder them in the exact execution sequence, add Markdown reference notes (also editable after completing a workout), override the rest time per workout, and see an estimated total duration.
- **Plans to build habits**: organize workouts into named plans (for example, by day or program), reorder plans and workouts, and start any workout directly from the Plan tab.
- **Starter yoga plan included**: the repository ships with a ready-to-import CSV at [`examples/rutinas_yoga_basicas.csv`](examples/rutinas_yoga_basicas.csv) containing five foundational yoga poses with images, Markdown descriptions, and step-by-step instructions, grouped into two starter workouts.
- **Full-screen workout player**: preparation countdown, automatic or manual advance, previous/next controls, rest screens between routines with a preview of the next routine, pause/resume, skip rest, and the option to continue from where you left off. Includes an image-only mode that hides the panel so you can follow the pose photo full screen.
- **Audio and voice coaching**: subtle countdown tones, repetition beeps, a clear end-of-step cue, and a distinct final gong. Optional text-to-speech reads titles/descriptions during preparation and rest, and reads each instruction when its step starts. Voice speed is adjustable from 0.5× to 1.5× (default 0.7×), and the device language is detected automatically.
- **Progress stats**: track completed workouts, total minutes, current and best streaks, workouts this week, a 7-day consistency chart, and your recent workout history.
- **Bulk CSV import**: import routines and instructions in one file, link them to workouts by name (missing workouts are created automatically), choose to skip or update duplicates, and optionally replace existing routines before importing.
- **Works offline**: routines, workouts, plans, settings, progress, and stats are stored locally with `shared_preferences`. Routine images are cached for offline viewing.
- **Thoughtful Android experience**: keeps the screen on during an active workout, continues timing with the screen locked, and exposes previous/pause/next controls through a foreground notification and lock-screen media session.
- **Customizable**: dark mode, rest time between routines, repetition interval, countdown seconds, instruction reading options, voice speed, and more.

## Download and install (Android APK)

Workout Yoga Stretch is distributed as a signed APK that you can install directly on Android, without needing Google Play.

**Requirements:** Android 7.0 (API 24) or newer.

1. Download the latest `Workout-Yoga-Stretch-v1.0.0.apk` from the [Releases](https://github.com/Frecuenza/workout-yoga-stretch/releases/latest) page.
2. Open the downloaded file on your Android device.
3. If Android asks, allow installing from this source (for example, your browser or file manager): **Settings → Apps → Special access → Install unknown apps**.
4. Tap **Install**, then open **Workout Yoga Stretch**.

**Updating:** install the newer APK over the existing app. Your routines, workouts, plans, and stats are kept as long as updates are signed with the same key. Uninstalling the app removes all local data.

**Optional integrity check:** compare the APK's SHA-256 with the value published in the release notes:

```bash
sha256sum Workout-Yoga-Stretch-v1.0.0.apk
```

## Quick start

1. **Create routines**: open the **Rutinas** tab and add a routine. Choose a duration in seconds or a number of repetitions, optionally add an image, Markdown description, and numbered instructions.
2. **Create a workout**: open **Workouts**, add routines, and drag them into the order you want.
3. **Build a plan**: in the **Plan** tab, add workouts to a named plan.
4. **Start training**: press ▶ on a workout or plan item. Use the player controls to pause, skip, go back, adjust rest, or switch to image-only mode.
5. **Review progress**: check the **Stats** tab for totals, streaks, the weekly chart, and history.

To try the included starter yoga content, open **Config. → Importar rutinas (CSV)**, select [`examples/rutinas_yoga_basicas.csv`](examples/rutinas_yoga_basicas.csv), and confirm. The poses and starter workouts are created automatically.

### Default timer settings

All defaults are adjustable in **Config.** (Settings):

| Setting | Default |
| --- | --- |
| Rest between routines | 15 seconds |
| Repetition interval | 6 seconds |
| Countdown warning | 3 seconds |
| Read instructions aloud | On |
| Say repetition count in instructions | On |
| Say duration in seconds in instructions | Off |
| Voice speed | 0.7× (range 0.5×–1.5×) |
| What to read during preparation/rest | Title |
| Dark mode | Off |

> The current in-app interface strings are in Spanish. Code, documentation, CSV aliases, and voice language detection are ready for English and other device languages.

## CSV import format

The CSV importer creates or updates **routines** and links them to **workouts** by name. A header row is recommended but optional.

| Column | Accepted header names | Notes |
| --- | --- | --- |
| Routine name | `name`, `nombre`, `rutina` | Required |
| Duration | `duration`, `duration (sec)`, `duration (seconds)`, `duracion`, `duracion (seg)` | In seconds |
| Repetitions | `reps`, `repeticiones` | Used when duration is empty or zero |
| Image | `photo`, `image`, `picture`, `foto`, `imagen`, `url` | Optional image URL |
| Description | `description`, `descripcion` | Optional Markdown |
| Workouts | `workout`, `workouts` | Separate multiple names with `|` or `;` |
| Instructions | `instructions`, `steps`, `instrucciones`, `instruccion`, `pasos` | Optional step-by-step instructions |

A routine needs **either duration or repetitions** in each row. If both are present, duration wins. Fields containing commas or line breaks must be wrapped in double quotes; escape a literal quote by doubling it (`""`).

### Example CSV

```csv
name,duration,reps,photo,description,workout,instructions
Cat-Cow,30,0,https://example.com/cat-cow.jpg,"**Cat-Cow**. Move slowly with your breath.",Morning Yoga,"On all fours:seconds:10|Arch and round:seconds:20|Repeat:reps:5"
Squats,0,20,,Three controlled sets,Legs|Morning Yoga,
Breathing,,,,"Inhale and exhale slowly.",Morning Yoga,"Inhale:seconds:10|Exhale:seconds:20|Repeat:reps:5"
```

### Instructions in one cell

Instructions go in a single cell, with steps separated by `|`. Each step uses:

```text
text:type:amount
```

- `type` is `seg` or `rep` (also accepted: `s`, `segundo`, `segundos`, `second`, `seconds`; `r`, `repeticion`, `repeticiones`, `reps`, `repetition`, `repetitions`).
- Each step uses either seconds or repetitions, never both; different steps can mix types.
- The step text may contain colons — only the last two separators split `text:type:amount`.
- When instructions are present, row-level duration/reps are ignored and the routine totals are summed from its steps.
- An empty step, missing text, non-positive amount, or unknown type reports an error with the row and step number and skips that row.

Additional import behavior:

- Workout links are case-insensitive and are created even when an existing routine is updated.
- Enable **update existing** to overwrite routines with matching names; otherwise duplicates are skipped.
- Enable **delete existing routines** to remove all routines (and their workout links) before importing; workouts themselves are kept.
- A summary shows deleted, created, updated, skipped, workouts created, new links, and errors.

## Build from source

### Requirements

| Tool | Version |
| --- | --- |
| Flutter | 3.50.0 (`stable`) |
| Dart SDK | `^3.14.0` |
| Java (Android) | JDK 17 |
| Android SDK | API 36 (`compileSdk`) |

Check your environment with:

```bash
flutter --version
flutter doctor -v
```

### Run locally

```bash
git clone https://github.com/Frecuenza/workout-yoga-stretch.git
cd workout-yoga-stretch
flutter pub get
```

Run on Android (device or emulator):

```bash
flutter devices
flutter run
```

Run on Web/Chrome:

```bash
flutter run -d chrome
```

Build a static web version:

```bash
flutter build web
python3 -m http.server 8080 --directory build/web
```

Then open `http://localhost:8080`.

### Tests and analysis

```bash
flutter test
flutter analyze
```

### Release signing and builds

Signing credentials are read from environment variables or from `android/key.properties` (ignored by Git — never commit keystores or passwords):

- `ANDROID_KEYSTORE_PATH` / `storeFile`
- `ANDROID_KEYSTORE_PASSWORD` / `storePassword`
- `ANDROID_KEY_ALIAS` / `keyAlias`
- `ANDROID_KEY_PASSWORD` / `keyPassword`

Build a signed APK for direct distribution and print its SHA-256 and certificate fingerprint:

```bash
./tool/build_release_apk.sh
```

Or build directly:

```bash
flutter build apk --release
```

Build an Android App Bundle (AAB) for Google Play:

```bash
flutter build appbundle --release
```

Generated artifacts:

- APK: `build/app/outputs/flutter-apk/app-release.apk`
- AAB: `build/app/outputs/bundle/release/app-release.aab`

Optional update checks use a JSON manifest (see [`tool/update.json.example`](tool/update.json.example)); the app only opens the download URL in the browser and never installs an APK silently. URLs can be configured at build time with `--dart-define`:

- `APP_UPDATE_MANIFEST_URL`
- `APP_WEBSITE_URL`
- `APP_PRIVACY_POLICY_URL`
- `APP_SIGNING_CERT_SHA256`

## Project structure

```text
lib/
├── main.dart                  # App bootstrap and providers
├── app_info.dart              # Version and configurable URLs
├── models/                    # Rutina, Workout, Instruccion, progress, stats
├── services/                  # Local persistence, CSV import, TTS, audio, cache, updates
├── screens/                   # Plan, Workouts, Routines, Player, Stats, Settings, About
├── widgets/                   # Cached remote image with proxy fallback
└── utils/                     # Theme colors, duration helpers, URL/name helpers
examples/
└── rutinas_yoga_basicas.csv   # Ready-to-import starter yoga plan
tool/
├── build_release_apk.sh       # Signed APK build + SHA-256 + cert info
└── update.json.example        # Update manifest example
```

## Data, privacy, and permissions

- All user content is stored locally on the device/browser using `shared_preferences`; there is no synchronization between devices. Clearing app data resets the content.
- No account, backend, ads, or analytics are included.
- Remote routine images are fetched over HTTPS and cached locally (up to 1000 images for 30 days). A public image proxy (`wsrv.nl`) is used as a fallback for hosts with CORS or rate-limit issues; the proxy base URL is configurable in `lib/utils/image_url.dart`.
- Android permissions: `INTERNET` (remote photos), `WAKE_LOCK` (keep timing while the screen is off), `POST_NOTIFICATIONS` (lock-screen media controls, requested at runtime on Android 13+), `FOREGROUND_SERVICE`, and `FOREGROUND_SERVICE_MEDIA_PLAYBACK`.
- No storage permissions are requested; CSV files are selected through the system file picker.
- Cleartext HTTP traffic is disabled in release builds.

## License

MIT License. See [LICENSE](LICENSE).

## Repository

- GitHub: <https://github.com/Frecuenza/workout-yoga-stretch>
