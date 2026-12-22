# Week 2 — Design

## Figma

Clickable prototype: https://www.figma.com/design/cxuWXGPX1GVQac9UaxDn3b/Untitled

Screens in this folder (`screens/`):

| File | Screen |
|---|---|
| `figma-login.png` | Login (M1) |
| `figma-home.png` | Home / dashboard (M2) |
| `figma-plant.png` | Plant: sensors, Manual / Auto, action (M2–M4) |
| `gardens.png`, `bed.png`, `devices.png`, `alerts.png`, `history.png`, `settings.png`, `chat.png` | First Tamyr mockups of every screen |
| `tamyr-screens-1.png`, `tamyr-screens-2.png`, `main.png` | Overview sheets |

## Style

| | |
|---|---|
| Logo | Green house outline with a sprout inside |
| Colors | Mint background `#F2F7F0`, leaf green `#5E9C58` (buttons), dark green `#2F6B35` (logo, headings), white cards, red `#E0352B` for problems |
| Font | Inter |
| Why | Green and soft shapes feel natural and calm; big friendly characters suit schoolchildren; red is used only when a plant needs help |

## Key scenarios (click-through)

1. Open the app → in 5 seconds see if all plants are fine (faces + “friends need help” bar).
2. Overheating alert → open the bed → **Open window** → temperature drops.
3. Switch to **Auto** and leave for the weekend.
4. **History** → weekly chart → find the day the plants lacked water.

## Data structure (Cloud Firestore)

| Path | Fields |
|---|---|
| `users/{uid}` | `name`, `role` |
| `greenhouses/{id}` | `ownerId`, `name`, `plantName`, `cropKey`, `personality`, `place`, `mode`, `current {airTemp, airHumidity, soilMoisture, light, updatedAt}`, `settings {…}` |
| `greenhouses/{id}/devices/{deviceId}` | `name`, `isOn`, `changedBy`, `changedAt`, `order` |
| `greenhouses/{id}/history/{auto}` | `ts`, `airTemp`, `airHumidity`, `soilMoisture`, `light` (every 30 min, 7+ days) |
| `greenhouses/{id}/events/{auto}` | `ts`, `deviceId`, `isOn`, `by`, `byName` |
| `alerts/{auto}` | `ownerId`, `greenhouseId`, `plantName`, `cropKey`, `param`, `value`, `message`, `ts`, `read` |

## App diagram

```mermaid
flowchart LR
  subgraph App[Flutter app]
    S[Screens: login, beds, bed, devices, chat, history, alerts, settings]
    L[Data layer: repositories.dart]
    A[Automation M4 + Alerts M5]
  end
  S --> L
  A --> L
  L <-->|read live / write commands| F[(Firebase: Auth + Firestore)]
  SIM[Node.js simulator] -->|readings every 30 s| F
  F -->|device commands| SIM
```

**What happens when the user presses “Water”:** the screen calls `setDevice(bed, 'irrigation', true)` in the data layer → Firestore writes `devices/irrigation.isOn = true` and an event in `events` → the simulator sees the change and raises soil moisture → new readings come back to the app through the live stream → the plant’s face and numbers update.

## Stack

- **Flutter** — one code base for Android (and iOS/web), fast UI, good for custom characters.
- **Firebase Auth + Cloud Firestore** — ready login, live updates without our own server, offline cache that helps with M8.
- **Node.js simulator** — replaces the hardware: sends readings every 30 s and executes commands.
