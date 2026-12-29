# Tamyr 🌱

**Tamyr helps a school eco club look after its greenhouse: every plant becomes a character that tells you how it feels, and students control watering, light and ventilation from their phones.**

“Tamyr” means both *root* and *close friend* in Kazakh.

Flutter app · demo backend (no keys) or Firebase (Auth + Cloud Firestore) · Node.js greenhouse simulator.

> This repository used to contain the *Chatterleaf* prototype. Tamyr replaces it (branch `tamyr`); the old code stays in the Git history.

## Signature feature: the talking plant

| Character | Crop | Personality |
|---|---|---|
| Monstera | monstera | cheerful optimist |
| Calathea | calathea | kind grump |
| Basil | basil | gentle and polite |

The character's face follows the sensors: happy, hot (sweat drop), thirsty (sad brows), cold (blue, chattering), asleep (no data).
In the chat you can ask “How are you?”, “Thirsty?”, “Why do you need light?”. The plant answers with real numbers and, when it feels bad, shows a button: **Water me**, **Open window**.
All of it is in `lib/logic/plant_talk.dart` — no internet, no paid AI, no keys.

Tracks: **Education** (the plant explains photosynthesis, water, temperature; activity log of students on duty; mood diary) and **Agro-intelligence** (crop profiles with preset thresholds and facts).

## Project status

| Week | What | Status |
|---|---|---|
| 1 | Idea, team, charter | done |
| 2 | Design, Figma, diagram | done |
| 3 | App skeleton and data: all screens, Firebase, test data, data layer | done |
| 4 | Login, dashboard, control (M1–M3) | next |
| 5 | Automation, alerts, history, settings, offline (M4–M8) | planned |
| 6 | Extra feature, APK, demo video, final defense | planned |

## Documents by week

Everything for the weekly defenses is in [`docs/`](docs/README.md): charter, design, data, M1–M8 defense steps, final checklist.

## Run

```bash
flutter pub get
flutter run            # demo mode: in-memory database + simulator, no setup
flutter test
```

Demo accounts (demo mode only):

| Email | Password | What you see |
|---|---|---|
| `aigul@tamyr.app` | `password123` | School No. 12 — Monstera, Calathea, Basil |
| `school5@tamyr.app` | `password123` | School No. 5 — one bed (shows M1 isolation) |

### Firebase mode

1. Create a Firebase project → enable **Email/Password** in Authentication → create **Cloud Firestore** → paste `firestore.rules` into the *Rules* tab and press **Publish**.
2. Connect the Android app to your project (adds `google-services.json` and `lib/firebase_options.dart`, both are in `.gitignore`):
   ```bash
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   flutterfire configure --project=<your-project-id> --platforms=android
   ```
3. Fill the database with test data and start the live simulator:
   ```bash
   cd simulator
   cp .env.example .env        # Windows: copy .env.example .env
   # open .env and set SEED_PASSWORD (6+ characters)
   # put serviceAccountKey.json into this folder (ignored by git, never commit it)
   npm install
   npm run seed                # 2 accounts, 5 beds, 7 days of history with out-of-range values
   npm start                   # new readings every 30 s, executes device commands
   ```
   Keep `npm start` running while you use the app: without fresh data for 2 minutes, the plants fall asleep.
4. Run the app (a release build is much faster than a debug build on an emulator):
   ```bash
   flutter run --release --dart-define=USE_FIREBASE=true
   flutter build apk --dart-define=USE_FIREBASE=true   # APK: build/app/outputs/flutter-apk/
   ```

Sign in with `aigul@tamyr.app` or `school5@tamyr.app` and the password from your `simulator/.env`.

### Security

- `serviceAccountKey.json`, `.env`, `google-services.json` and `firebase_options.dart` are in `.gitignore` and must never be committed. The Admin SDK key gives full access to the database and ignores the security rules.
- If a key was ever shared or committed, delete it in Google Cloud (IAM & Admin → Service accounts → Keys) and create a new one. Deleting the file from the repository is not enough: it stays in the Git history.
- Run `git status` before every commit.
- `firestore.rules`: a user can read and change only the beds where `ownerId` equals their own uid.

## Defense steps M1–M8 (demo mode)

1. **M1 Login** — sign in as `aigul@…`; try a wrong password → clear error. Sign out (Settings) and sign in as `school5@…` → only its own bed.
2. **M2 Dashboard** — *Our beds*: 4 characters with mood, temperature and soil bar; black card “2 friends need help”. Values update every 5 s by themselves.
3. **M3 Control** — open Monstera → **Devices** → switch the window: the plant reacts, temperature starts to drop, the log records who did it.
4. **M4 Modes** — tap **Manual mode / Auto mode** on the bed card or the *Auto mode* switch in Devices. Settings → Demo tools → **Dry soil** on Calathea → in Auto, watering turns on by itself.
5. **M5 Alerts** — Settings → Demo tools → **Heat wave** on Monstera (45 °C) → an in-app banner in Monstera’s voice appears; the Alerts tab lists it; tapping opens the bed.
6. **M6 History** — bed → **Mood diary**: Day / Week / Month, charts of soil water and temperature from stored history; the month calendar shows a face for every day (Friday’s drought is visible on Calathea).
7. **M7 Settings** — bed → ⚙: crop profiles, thresholds, light schedule, °C/°F. `-50` or min ≥ max is rejected. New thresholds are used by automation immediately.
8. **M8 No internet** — Settings → Demo tools → **Simulate no internet**: red bar, plants fall asleep after 2 minutes without data, commands are queued; switch back → everything recovers. In Firebase mode the same happens when the phone goes offline or the simulator is stopped.

## Structure

```
lib/
  main.dart                 start, chooses demo or Firebase
  data/                     DATA LAYER — screens never talk to a database directly
    models.dart             Greenhouse (bed), Readings, Device, Settings, History, Alert…
    repositories.dart       interfaces + ConnectivityService (M8)
    mock_backend.dart       demo database + simulator (default)
    firebase_backend.dart   Firebase Auth + Firestore
    automation_service.dart M4 rules
    alert_service.dart      M5 alerts in the plant's voice
  logic/                    pure Dart, covered by tests
    plant_talk.dart         talking plant
    mood.dart, status.dart  mood and thresholds
    crop_profiles.dart      crop presets and facts
  theme/app_theme.dart      design tokens (same as the mockups)
  widgets/plant_avatar.dart kawaii sticker characters, drawn in code
  widgets/common.dart       pill buttons, gauges, chips, offline bar…
  screens/                  login, beds, bed, chat, devices, diary, alerts, settings, log
simulator/                  Node.js seed + live simulator for Firebase mode
design/                     character sheet
firestore.rules             owner-only access
```

### Firestore structure

| Path | Fields |
|---|---|
| `users/{uid}` | `name`, `role` |
| `greenhouses/{id}` | `ownerId`, `name`, `plantName`, `cropKey`, `personality`, `place`, `mode`, `current {airTemp, airHumidity, soilMoisture, light, updatedAt}`, `settings {…}` |
| `greenhouses/{id}/devices/{deviceId}` | `name`, `isOn`, `changedBy`, `changedAt`, `order` |
| `greenhouses/{id}/history/{auto}` | `ts`, `airTemp`, `airHumidity`, `soilMoisture`, `light` (every 30 min, 7+ days) |
| `greenhouses/{id}/events/{auto}` | `ts`, `deviceId`, `isOn`, `by`, `byName` |
| `alerts/{auto}` | `ownerId`, `greenhouseId`, `plantName`, `cropKey`, `param`, `value`, `message`, `ts`, `read` |

## Team

| Member | Role | Parts |
|---|---|---|
| Inabat | Team lead, data and automation | Firebase, security rules, test data, simulator, M1, M4, M5, M8 |
| Saida | Design and UI | Theme and colors, dashboard (M2) |
| Aisha | Design and UI | Device control (M3), matching the Figma mockups |
| Symbat | History and talking plant | History charts (M6), settings (M7), plant chat |

Every member makes commits from their own GitHub account in their own part of the project.

## Website (GitHub Pages)

Every push to `main` or `tamyr` builds the web version (demo mode) and publishes it:
**https://zhaolushka.github.io/chatterleaf-/**

One-time setup: repository **Settings → Pages → Source: GitHub Actions**. The first build takes ~3–5 minutes (tab *Actions*).

## Design

The interface follows the GreenHouse Figma mockups: a mint background, white rounded cards with soft shadows, leaf-green buttons and the Inter font.

- **Login:** a green house logo, Email and Password fields, a red error line and a green **Log In** button.
- **Home:** “Hello, name!”, a light-green “friends need help” bar and a 2-column grid of white plant cards with temperature and soil water.
- **Plant:** the character, its name and mood, four sensor tiles (air temperature, soil humidity, air humidity, light), **Manual / Auto**, the main green action and **Chat** / **History** buttons.
- **Bottom bar:** Home, Chats, Notifications, Settings.

Plants are shown as photos from the Figma mockups (`assets/plants/`); a plant that has no fresh data turns grey. Also styled after Figma: devices with the Smart Control Center and the offline view, notifications, history with parameter tabs and an observation card, threshold settings and the plant chat.

## Devices

The control screen has four devices: watering, window ventilation, lighting, and a heater. Each device has its own switch. When a device is turned on, the plant reacts to the change.

## Talking Plant

The Talking Plant feature allows users to communicate with their plants. The plant Monstera answers questions using sensor data.

Example:

User: How are you?

Monstera: It's 24 °C here — just right! But my soil is dry: 24%.

If the plant needs water, a Water button appears.
