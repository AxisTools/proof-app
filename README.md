# Axis Hunt

Native iOS 17+ SwiftUI hunter. Offline-first, no backend, no paid APIs.
Radar map, AR Scan (ARKit + RealityKit, procedural entities, no 3D files),
Vault grid, Profile. True black, no dark blue, no gold.

## Build on Windows via GitHub Actions (free)
1. Create a GitHub repo (public = free macOS minutes; private has a monthly free allowance).
2. Push this whole folder to the repo root (`project.yml` and `.github/` at top level).
3. GitHub repo > Actions tab > "Build AxisHunt IPA" > Run workflow.
4. When green, download the `AxisHunt-ipa` artifact, unzip it to get `AxisHunt.ipa`.

## Sideload
- Sideloadly (Windows): install iTunes/iCloud from Apple (not Microsoft Store versions),
  connect iPhone by cable, drag `AxisHunt.ipa` in, sign in with your Apple ID, Start.
- AltStore: install AltServer on Windows, same cable step, then install the IPA from AltStore.
- Free Apple ID signing expires every 7 days; re-sideload to refresh. Progress stays on phone.
- First launch: Settings > General > VPN & Device Management > trust your Apple ID.
- Allow Location (When In Use) and Camera when asked.

## Play
1. Radar tab: tap SET HOME BASE at your house (live GPS, no fake coordinates).
2. Spawns appear inside your radius (default 250m) + 2 indoor spawns at home.
3. Tap ENGAGE SCAN, then CONTAIN within 60m. Indoor/demo: Profile > Demo Spawn ON.
4. Scan tab bottom-left toggles AR / fallback radar for low light.
5. Profile: radius slider, export JSON, reset.

## Prerequisites
- iPhone on iOS 17+ with ARKit (iPhone 6s or newer; best on newer models).
- Windows PC + GitHub account for the build; Sideloadly or AltStore for install.
- No Mac, no paid developer account required.

## Files
- `project.yml` XcodeGen spec (bundle id com.kayden.axishunt)
- `AxisHunt/Info.plist` camera + location permissions
- `AxisHunt/AxisHuntApp.swift`, `Models.swift`, `Store.swift`, `LocationManager.swift`
- `AxisHunt/Views/` ContentView, RadarView, ScanView, VaultView, ProfileView
- `.github/workflows/build-ipa.yml` unsigned IPA build
