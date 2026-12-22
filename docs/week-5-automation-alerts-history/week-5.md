# Week 5 — Automation, alerts, history (M4–M8)

## Checklist

| Item | Status | Where in the code |
|---|---|---|
| M4 Manual / Auto switch | ✅ | plant screen (Manual / Auto), Devices screen |
| M4 Rule: soil below threshold → watering on | ✅ | `lib/data/automation_service.dart` (soil < soilMin → watering; temp > tempMax → window) |
| M5 Alert when a value leaves its range | ✅ | `lib/data/alert_service.dart`; in-app banner in `home_shell.dart`; Notifications tab |
| M5 Tapping the alert opens the right screen | ✅ | `alerts_screen.dart` opens the bed |
| M6 Charts of 2+ parameters, period day / week | ✅ | `lib/screens/history_screen.dart` (soil water and temperature; Day / Week / Month) |
| M7 Thresholds, schedule, units; automation uses new values | ✅ | `lib/screens/bed_settings_screen.dart`; automation reads settings each time |
| M7 Wrong values rejected | ✅ | `settings.validate()` in `lib/data/models.dart` (−50 or min ≥ max) |
| M8 “No connection” message, no crash, recovers | ✅ | `ConnectivityService` in `repositories.dart`; red bar in `common.dart` |

## Defense steps (as the instructor will do)

1. **Auto mode.** Switch the bed to **Auto**. Instructor sets `current.soilMoisture = 20` in Firestore → watering turns on by itself (Devices shows *by Auto mode*).
2. **Alert.** Instructor sets `current.airTemp = 45` → banner in the plant’s voice appears; it is also in **Notifications**; tap → opens the bed.
3. **History.** Plant → **History** → switch Day / Week / Month.
4. **Settings.** ⚙ → change *soil min* (e.g. 40%) → Save → automation now waters below 40%. Try `-50` → error, not saved.
5. **No internet.** Turn off the phone’s Wi-Fi/mobile data → red “No connection” bar, plants fall asleep after 2 min; turn on → everything recovers.

In demo mode the same can be shown with Settings → Demo tools: **Dry soil**, **Heat wave**, **Simulate no internet**.

## Answers to example questions

- **Where is the automatic rule checked?** `lib/data/automation_service.dart`, method `_apply`: it runs on every new reading when the bed is in Auto.
- **What if the user sets a threshold of −50%?** `GreenhouseSettings.validate()` rejects it and the settings screen shows an error; nothing is saved.
- **How does the app notice the internet is back?** Firestore marks data from the local cache (`isFromCache`). When fresh server data arrives again, `ConnectivityService` turns online, the bar disappears and queued commands are sent.
