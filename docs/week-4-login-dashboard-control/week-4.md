# Week 4 — Login, dashboard, control (M1–M3)

## Checklist

| Item | Status | Where |
|---|---|---|
| M1 Login and logout; wrong password shows an error | ✅ | `lib/screens/login_screen.dart`, Settings → Sign out |
| M1 Each user sees only their own greenhouse | ✅ | `firestore.rules` (`ownerId == uid`); `school5@tamyr.app` sees one bed |
| M2 4+ parameters and last update time | ✅ | plant screen: air temperature, soil humidity, air humidity, light, “Updated …” |
| M2 Values update by themselves | ✅ | Firestore live streams (`watchGreenhouse`) |
| M3 3+ devices; state changes in the database within 5 s; app shows it | ✅ | `lib/screens/devices_screen.dart`: watering, window, lighting, heater |
| Screens look like Figma | ✅ | branch `figma-design` |

## Defense steps

1. Log in as `aigul@tamyr.app`. Then try a wrong password → “Wrong email or password”.
2. Sign out, log in as `school5@tamyr.app` → only its own bed.
3. The instructor changes a value in the Firestore console → it appears on the dashboard without a restart.
4. Open a bed → **Devices** → switch each device; show `isOn` changing in the console.

## Answers to example questions

- **How does the app know a value changed?** It listens to a Firestore live stream (`snapshots()`); every change is pushed to the app.
- **What if two users press the same button?** Both write to the same document; the last write wins and both phones see the same final state. The log shows who pressed it.
- **Where is the login checked?** Firebase Auth checks email and password (`firebase_backend.dart`); the rules in `firestore.rules` check that the user owns the bed.
