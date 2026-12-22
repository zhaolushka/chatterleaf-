# Week 6 — Extra feature and final defense

## Checklist

| Item | Status | What to do |
|---|---|---|
| Extra feature from week 1 (talking plant) works | ✅ | `lib/logic/plant_talk.dart`, chat screen |
| Tracks visible (Education, Agro-intelligence) | ✅ | crop profiles, facts in chat, mood diary, log |
| Everything from weeks 3–5 still works | ✅ in code | run the week 5 steps once more before the defense |
| APK installs on any Android phone | ⚠️ to make | `flutter build apk --dart-define=USE_FIREBASE=true` → `build/app/outputs/flutter-apk/app-release.apk` |
| Demo video, 2–3 min, 4 key scenarios | ⚠️ to make | script below |
| Presentation, up to 8 slides | ⚠️ to make | outline below |
| README: how to install and run | ✅ | root `README.md` |

## Demo video script (2–3 minutes)

1. **0:00–0:20** Login as `aigul@tamyr.app`; Home shows all plants and “friends need help”. *Scenario 1: in 5 seconds I know if all is fine.*
2. **0:20–1:00** Heat wave → alert from Tomi → open Tomi → **Open window** → temperature drops. *Scenario 2.*
3. **1:00–1:30** Switch to **Auto**; Dry soil on Cuke → watering turns on by itself. *Scenario 3: leave for the weekend.*
4. **1:30–2:00** **History** → Week → Friday’s drought on Cuke. *Scenario 4.*
5. **2:00–2:40** Chat with Tomi: “How are you?”, “Why do you need light?” → **Water me** button. *Our extra feature.*
6. **2:40–3:00** No internet → red bar → back online.

## Presentation outline (8 slides)

1. Tamyr — title, team
2. User’s problem — Aigul and the school eco club
3. Our solution — plants that talk
4. How it works — app, Firebase, simulator (diagram from week 2)
5. M1–M8 — one line each
6. Demo — screenshots or live
7. Talking plant and tracks — Education, Agro-intelligence
8. What we would add next — Kazakh/Russian interface, push notifications, photo diary

## Stress test (instructor)

| Instructor does | App must |
|---|---|
| Turns off the internet | show the red bar, not crash |
| Sets out-of-range values (45 °C, 0% soil) | show alerts, Auto reacts |
| Enters wrong thresholds (−50%) | reject them with a message |

## Who answers what

| Member | Part to explain |
|---|---|
| Inabat | Firebase, rules, simulator, automation (M4), alerts (M5), no internet (M8) |
| Saida | Theme, colors, dashboard (M2) |
| Aisha | Device control (M3), Figma design |
| Symbat | History (M6), settings (M7), talking plant |
