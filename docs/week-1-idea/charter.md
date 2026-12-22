# Week 1 — Project charter

## Name and description

**Tamyr** helps a school eco club look after its greenhouse: every plant becomes a character that tells you how it feels, and students control watering, light and ventilation from their phones.

*Tamyr* means both *root* and *close friend* in Kazakh.

## Target user

Aigul, a biology teacher who runs the eco club of School No. 12. The club has a small greenhouse with tomatoes, cucumbers, strawberries and herbs. Students are on duty in turns, but they forget to water the beds or to open the window on hot days, and on weekends nobody is there. Aigul cannot check the greenhouse all the time, and numbers like “soil 24%” mean little to 12-year-olds. She needs a tool that shows at once whether the plants are fine and gets students interested in caring for them.

## Our extra feature — the talking plant

Our app can **let each plant talk to students in its own voice** because our user is a school club where children understand “I’m thirsty!” faster than a table of numbers.

- Each crop is a character: Tomi (tomatoes), Cuke (cucumbers), Berry (strawberries), Dilly (herbs).
- The face follows the sensors: happy, hot, thirsty, cold, asleep (no data).
- In the chat the plant answers questions with real numbers and offers a button: **Water me**, **Open window**.
- Works offline, no paid AI and no keys (`lib/logic/plant_talk.dart`).

## Tracks

- **Education:** the plant explains photosynthesis, water and temperature; mood diary; log of students on duty.
- **Agro-intelligence:** crop profiles with preset thresholds and care facts.

## Modules M1–M8 in Tamyr

| Module | How it works in Tamyr |
|---|---|
| M1 Login | Email and password; each school sees only its own beds |
| M2 Dashboard | “Your Plants”: each bed with mood, temperature and soil water; “friends need help” bar; values update by themselves |
| M3 Control | Watering, window, lighting, heater; the plant reacts and the log records who switched it |
| M4 Modes | Manual / Auto; in Auto: dry soil → watering, too hot → window opens |
| M5 Alerts | Alert in the plant’s voice when a value leaves its range; tap opens the bed |
| M6 History | Mood diary: charts of soil water and temperature for day / week / month |
| M7 Settings | Crop profile, thresholds, light schedule, °C/°F; wrong values are rejected |
| M8 No internet | Red “no connection” bar, plants fall asleep, commands wait in a queue |

## Team

| Member | Role | Parts |
|---|---|---|
| Inabat | Team lead, data and automation | Firebase, security rules, test data, simulator, M1, M4, M5, M8 |
| Saida | Design and UI | Theme and colors, dashboard (M2) |
| Aisha | Design and UI | Device control (M3), matching the Figma mockups |
| Symbat | History and talking plant | History charts (M6), settings (M7), plant chat |

Repository: https://github.com/zhaolushka/chatterleaf-

## Defense steps

1. Say the name and the one-sentence description.
2. Describe Aigul and her problem.
3. Explain the talking plant and why a school club needs it.
4. Open GitHub: all members added, README lists roles.
