# Gauguin iOS app — build & run

The app **source** (`Sources/*.swift`) and an XcodeGen spec (`project.yml`) are complete. The `.xcodeproj` isn't committed — generate it, then build/run. (It depends on the local `../GauguinEngine` SwiftPM package.)

## Generate the Xcode project

**Option A — XcodeGen (CLI):**
```sh
# one-time: Homebrew's dir needs ownership fixed, then install the tool
sudo chown -R "$(whoami)" /opt/homebrew
brew install xcodegen
cd ios/GauguinApp && xcodegen generate
```

**Option B — Xcode GUI (no XcodeGen):** File ▸ New ▸ Project ▸ iOS App ("Gauguin", SwiftUI, iOS 17), save under `ios/GauguinApp/`; add the `Sources/*.swift` files; File ▸ Add Package Dependencies ▸ Add Local ▸ `ios/GauguinEngine`, link `GauguinEngine` to the app target.

## Build / run
```sh
cd ios/GauguinApp
xcodebuild -scheme Gauguin -destination 'platform=iOS Simulator,name=iPhone 16' build
```
Then ⌘R in Xcode (create an iPhone simulator first if none exist: Xcode ▸ Settings ▸ Platforms, or `xcrun simctl create`).

Expected: a 6×6 appears; tap a cell to select; number pad enters values; Notes toggles pencil marks; Clear/Undo work; duplicates turn red; the timer ticks; a correct solution shows "Solved! 🎉"; New Game regenerates by size/difficulty; relaunch resumes.

> The engine-side logic (`PlayGrid`, `GridGeometry`) is unit-tested (`cd ios/GauguinEngine && swift test --disable-sandbox`). The SwiftUI views below were written against the engine API but **not yet compiled** here (no Xcode project / simulator in the dev environment) — expect to fix minor compile issues on first build.
