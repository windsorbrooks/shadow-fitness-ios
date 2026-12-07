# ShadowHealth JS interface (native iOS wrapper)

The native app registers a custom Capacitor plugin named **`ShadowHealth`** (Swift: `ios/App/App/ShadowHealthPlugin.swift`).
It is **read-only**: it reads Apple Health, never writes.

## How the web app reaches it

The web build does not bundle `@capacitor/core`, so `npm run sync-web` injects `www/shadow-health.js`
before the app script. Inside the native app, any of these work (all point to the same object):

```js
const SH =
  window.ShadowHealth ||                                   // set by the shim
  (window.Capacitor && window.Capacitor.Plugins && window.Capacitor.Plugins.ShadowHealth) ||
  (window.Capacitor && window.Capacitor.registerPlugin && window.Capacitor.registerPlugin("ShadowHealth"));
// Raw fallback with no shim at all:
//   window.Capacitor.nativePromise("ShadowHealth", "getSleep", { date: "2026-12-07" })
```

Detection: `window.Capacitor?.isNativePlatform?.() && window.Capacitor.getPlatform() === "ios"` and
`window.Capacitor.isPluginAvailable("ShadowHealth")` (true once the shim has run). In Safari / the
home-screen web app none of these exist, so the web app should fall back to the Shortcut / manual entry.

Window events fired by the native shell:
- `shadowhealth:ready` (shim loaded, plugin usable)
- `shadowhealth:authorized` (first-launch Health sheet was answered; good moment to call `getDailySummary()`)

## Methods (all return Promises)

All `date` options are optional local dates `"YYYY-MM-DD"`; default is today.
Errors reject with `code` `"UNAVAILABLE"` (no Health on device, e.g. some iPads), `"BAD_DATE"`, or `"AUTH_FAILED"`.

| Method | Options | Resolves with |
|---|---|---|
| `isAvailable()` | none | `{ available: boolean, platform: "ios" }` |
| `requestAuthorization()` | none | `{ available: boolean, requested: boolean }` |
| `getSleep({ date? })` | date = the morning you woke up | `SleepResult` (below) |
| `getSteps({ date? })` | | `{ date, steps: number }` |
| `getActiveEnergy({ date? })` | | `{ date, kcal: number }` (Move / active calories) |
| `getRestingEnergy({ date? })` | | `{ date, kcal: number }` (resting / basal calories) |
| `getDailySummary({ date? })` | | `{ date, sleep: SleepResult, steps, activeKcal, restingKcal, source: "healthkit" }` |

```ts
type SleepResult = {
  date: string;            // "YYYY-MM-DD" (the wake-up day)
  hasData: boolean;
  start: string | null;    // ISO 8601 with local offset, e.g. "2026-12-06T22:41:00-06:00" (fell asleep)
  end: string | null;      // ISO 8601 (woke up)
  asleepMinutes: number;   // merged across iPhone / Apple Watch / other sources, no double counting
  inBedMinutes: number;
  hours: number;           // asleep hours, 1 decimal (falls back to in-bed time if only in-bed was logged)
  stages: { core: number; deep: number; rem: number; unspecified: number; awake: number }; // minutes
  source: "healthkit";
};
```

Notes
- "Last night" = sleep samples between 6:00 PM the evening before `date` and 6:00 PM on `date`.
- Steps / energy are summed from local midnight to midnight with HealthKit's de-duplicating `cumulativeSum`.
- HealthKit never tells an app whether *read* access was granted. If the user tapped "Don't Allow",
  queries just return `hasData: false` / `0`. Show a hint like "No Health data? Check Settings > Health >
  Data Access & Devices > Shadow Fitness" rather than an error.
- Authorization is requested automatically on first launch; calling `requestAuthorization()` again is
  harmless (iOS only shows the sheet for types not yet decided).

## Example

```js
async function pullHealth() {
  const SH = window.ShadowHealth;
  if (!SH) return null;                       // web build: use Shortcut / manual entry
  await SH.requestAuthorization();
  const s = await SH.getDailySummary();
  // s.sleep.hours >= 7  -> sleep quest done
  // s.steps >= stepGoal -> steps quest done
  return s;
}
window.addEventListener("shadowhealth:authorized", pullHealth);
```
