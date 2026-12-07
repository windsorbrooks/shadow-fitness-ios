# Shadow Fitness for iPhone (native wrapper)

A native iOS app that runs the [Shadow Fitness](https://windsorbrooks.github.io/shadow-fitness/) web app inside
[Capacitor](https://capacitorjs.com/) 9 and adds **Apple Health** (HealthKit): last night's sleep, today's steps,
active (Move) calories and resting calories. It asks for Health permission on first launch and fills the Today
Sleep and Health cards automatically.

- Web app source: [windsorbrooks/shadow-fitness](https://github.com/windsorbrooks/shadow-fitness) (pulled into `www/` by `npm run sync-web`)
- Native Health plugin: custom Swift plugin **`ShadowHealth`** (`ios/App/App/ShadowHealthPlugin.swift`), read-only
- JS contract: [INTERFACE.md](INTERFACE.md)
- Shortcut fallback for the Safari / home-screen version: [SHORTCUT_SETUP.md](SHORTCUT_SETUP.md)

## Requirements

- A Mac with **Xcode 27 or newer** (free from the Mac App Store) and the Command Line Tools (`xcode-select --install`)
- **Node.js 24+** (https://nodejs.org)
- An iPhone on iOS 16 or newer, a cable, and an Apple ID (free works; see below)

## Build and run

```bash
git clone https://github.com/windsorbrooks/shadow-fitness-ios.git
cd shadow-fitness-ios
npm install
npm run sync-web      # pulls the latest web app from GitHub into www/, then runs `npx cap sync ios`
npx cap open ios      # opens ios/App/App.xcodeproj in Xcode
```

In Xcode:
1. Select the **App** target, then **Signing & Capabilities**.
2. **Team:** pick your Apple ID (shows as *Your Name (Personal Team)*). Add it under Xcode > Settings > Accounts if needed.
3. **Bundle Identifier:** change `com.windsorbrooks.shadowfitness` to something unique, e.g. `com.yourname.shadowfitness`.
4. Confirm **HealthKit** is listed (it comes from `App/App.entitlements`). If not, click **+ Capability** and add **HealthKit**.
5. Plug in the iPhone, choose it as the run destination, and press **Run**.

On the iPhone: turn on **Settings > Privacy & Security > Developer Mode** (restart when asked), then trust your
developer certificate in **Settings > General > VPN & Device Management**. Open the app and allow Health access.

**Free Apple ID:** the app stops opening after 7 days; reconnect and press Run again (your data stays).
**Apple Developer Program ($99/yr):** 1-year installs, TestFlight (e.g. to share with family), App Store.

## Updating the web app inside the native app

```bash
npm run sync-web   # then press Run in Xcode again
```

Env overrides: `WEB_REF=<branch|tag>`, `WEB_REPO=<owner/name>`, `WEB_DIR=/path/to/local/built/files`.
`www/` is committed as a snapshot so `npx cap sync ios` works offline too.

## Project layout

| Path | What |
|---|---|
| `capacitor.config.json` | App id `com.windsorbrooks.shadowfitness`, name, dark background |
| `scripts/sync-web.mjs` | Downloads the built web app and injects `shadow-health.js` |
| `web-shim/shadow-health.js` | Exposes `window.Capacitor.Plugins.ShadowHealth` (the web build has no `@capacitor/core`) |
| `ios/App/App/ShadowHealthPlugin.swift` | HealthKit reads: sleep, steps, active and basal energy |
| `ios/App/App/ShadowBridgeViewController.swift` | Registers the plugin, asks for Health access on first launch |
| `ios/App/App/App.entitlements` | HealthKit entitlement |
| `ios/App/App/Info.plist` | `NSHealthShareUsageDescription` (read-only, so no update description) |
| `resources/` | Source icon and splash |
| `npm run check` | Sanity checks (no Xcode needed) |

## Your data

Progress is stored inside the app (on-device). It is **separate** from the Safari / home-screen copy of
Shadow Fitness, so starting the native app is a fresh save. Health data is read on-device and never leaves the phone.
