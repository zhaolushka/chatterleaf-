# Week 3 — App skeleton and data

## Checklist

| Item | Status | Where |
|---|---|---|
| Project runs on a phone or emulator | ✅ | Flutter project; `flutter run` |
| All screens from Figma open through navigation | ✅ | `lib/screens/` (login, beds, bed, devices, chat, history, alerts, settings, log) |
| Database: 4+ readings, 3+ devices, settings, 7+ days of history | ✅ | Firestore, see week 2 data structure |
| Test data with out-of-range values (e.g. 45 °C) | ✅ | `simulator/seed.js` (heat to 45 °C, dry soil on Friday) |
| App shows data from the database | ✅ | every screen reads through the data layer |
| Data layer in separate files | ✅ | `lib/data/repositories.dart`, `firebase_backend.dart`, `mock_backend.dart` |
| No keys or passwords on GitHub | ✅ | `.gitignore`: `serviceAccountKey.json`, `.env`, `google-services.json`, `firebase_options.dart` |

## Defense steps

1. Launch the app and open every screen.
2. Open the Firebase console → Firestore → show `greenhouses`, `devices`, `history`.
3. Change `current.airTemp` in the console → the value changes in the app.
4. Show `lib/data/` (data layer) and `.gitignore` (keys).

## Answers to example questions

- **In which file does the app connect to the database?** `lib/data/firebase_backend.dart`; `lib/main.dart` chooses demo or Firebase.
- **How is the history stored?** In `greenhouses/{id}/history`, one document every 30 minutes with the four readings.
- **What if the keys were on GitHub?** Anyone could read and change our database; the Admin key even ignores the security rules. We would have to delete the key in Google Cloud and create a new one.
