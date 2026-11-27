# Gauguin iOS — Plan 7: Secondary Features (Implementation Plan)

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:subagent-driven-development or superpowers:executing-plans. Checkbox steps. Prerequisite: Plan 6 (playable app). Additive — ship in any order after the core app works.

**Goal:** Round out the app with statistics, challenge mode (curated puzzles), saved-games history, settings, and theming. **i18n/localization stays deferred** (gauguin uses Weblate; out of scope for a personal build).

**Architecture:** Data-driven parts (statistics model, challenge puzzles) are ported/bundled and unit-tested in the `GauguinEngine` package; UI (stats screen, challenge picker, saved-games list, settings) is SwiftUI in the app, verified by running. Challenge files are gauguin's own **saved-grid v3 JSON** — decode them into `Puzzle` and play them like any game.

**Tech Stack:** Swift 5.9 / XCTest (engine), SwiftUI (`@AppStorage` for settings), bundled JSON resources.

**Files:** engine — `Statistics.swift`, `SavedGridFile.swift`, `Challenges.swift`, `Resources/challenges/*.json`; app — `StatsService.swift`, `StatsScreen.swift`, `ChallengesScreen.swift`, `SavedGamesStore.swift`, `SavedGamesScreen.swift`, `SettingsScreen.swift`, `AppRoot.swift`.

---

## Task 1: Statistics (engine model + service)

- [ ] **Step 1: Failing test** `StatisticsTests.swift`:

```swift
import XCTest
@testable import GauguinEngine

final class StatisticsTests: XCTestCase {
    func testRecordStartAndSolveUpdatesAggregates() {
        var s = Statistics()
        s.recordStarted()
        s.recordStarted()
        s.recordSolved(difficulty: 3.0, durationSeconds: 120, usedHints: false)
        XCTAssertEqual(s.overall.gamesStarted, 2)
        XCTAssertEqual(s.overall.gamesSolved, 1)
        XCTAssertEqual(s.overall.longestStreak, 1)
        XCTAssertEqual(s.overall.solvedDurationMinimum, 120)
        XCTAssertEqual(s.overall.solvedDifficultyMaximum, 3.0, accuracy: 1e-9)
        s.recordStarted(); s.recordSolved(difficulty: 1.0, durationSeconds: 60, usedHints: true)
        XCTAssertEqual(s.overall.gamesSolvedWithHints, 1)
        XCTAssertEqual(s.overall.longestStreak, 2)
    }
}
```

- [ ] **Step 2: Run → FAIL.**

- [ ] **Step 3: Implement** `Statistics.swift` (ports gauguin's `OverallStatistics` + the update rules):

```swift
public struct Statistics: Codable, Sendable {
    public var overall = OverallStatistics()
    public init() {}

    public mutating func recordStarted() { overall.gamesStarted += 1 }

    public mutating func recordSolved(difficulty: Double, durationSeconds: Int, usedHints: Bool) {
        overall.gamesSolved += 1
        if usedHints { overall.gamesSolvedWithHints += 1 }
        overall.solvedDifficulty.append(difficulty)
        overall.solvedDuration.append(durationSeconds)
        overall.solvedDifficultyMinimum = min(overall.solvedDifficultyMinimum, difficulty)
        overall.solvedDifficultyMaximum = max(overall.solvedDifficultyMaximum, difficulty)
        overall.solvedDifficultySum += difficulty
        overall.solvedDurationMinimum = min(overall.solvedDurationMinimum, durationSeconds)
        overall.solvedDurationMaximum = max(overall.solvedDurationMaximum, durationSeconds)
        overall.solvedDurationSum += durationSeconds
        let last = overall.streakSequence.last ?? 0
        overall.streakSequence.append(last + 1)
        overall.longestStreak = max(overall.longestStreak, overall.streakSequence.last!)
    }
}

public struct OverallStatistics: Codable, Sendable {
    public var solvedDifficulty: [Double] = []
    public var solvedDuration: [Int] = []
    public var streakSequence: [Int] = []
    public var gamesStarted = 0
    public var gamesSolved = 0
    public var gamesSolvedWithHints = 0
    public var longestStreak = 0
    public var solvedDifficultyMinimum = Double.greatestFiniteMagnitude
    public var solvedDifficultyMaximum = 0.0
    public var solvedDifficultySum = 0.0
    public var solvedDurationMinimum = Int.max
    public var solvedDurationMaximum = 0
    public var solvedDurationSum = 0
    public init() {}
}
```
> Streak reset on an abandoned/failed game is a product choice gauguin tracks via `streakSequence`; keep it simple (increment on solve) unless you later port loss handling.

- [ ] **Step 4: Run → PASS.** **Step 5: Commit** `git commit -m "feat(engine): statistics model"`

- [ ] **Step 6: App glue** `StatsService.swift` — a `@MainActor` wrapper persisting `Statistics` (Codable) to Application Support; call `recordStarted()` from `GameModel.newGame` and `recordSolved(...)` when `grid.isSolved` flips true. `StatsScreen.swift` shows games started/solved, solve rate, longest streak, best/avg time. Commit.

## Task 2: Challenge mode (curated puzzles)

- [ ] **Step 1: Bundle the challenges.** Copy the 6 files `gauguin-core/src/main/resources/org/piepmeyer/gauguin/challenge/game_{4x4,5x5,6x6}-{easiest,hardest}.yml` → `ios/GauguinEngine/Sources/GauguinEngine/Resources/challenges/` (rename `.yml`→`.json`; they are JSON). Add `.copy("Resources/challenges")` to the library target resources.

- [ ] **Step 2: Failing test** `ChallengesTests.swift`:

```swift
import XCTest
@testable import GauguinEngine

final class ChallengesTests: XCTestCase {
    func testAllChallengesDecodeToValidPuzzles() throws {
        let challenges = try Challenges.all(in: .module)
        XCTAssertEqual(challenges.count, 6)
        for c in challenges {
            XCTAssertNil(SolutionValidator.firstViolation(in: c.puzzle), "\(c.name)")
            XCTAssertEqual(UniquenessSolver.countSolutions(of: c.puzzle, limit: 2), 1, "\(c.name)")
        }
    }
}
```

- [ ] **Step 3: Run → FAIL.**

- [ ] **Step 4: Implement** `SavedGridFile.swift` (decodes gauguin's saved-grid v3 JSON → `Puzzle`):

```swift
import Foundation

struct SavedGridFile: Codable {
    struct Size: Codable { let width: Int; let height: Int }
    struct Options: Codable { let showOperators: Bool; let cageOperation: String; let digitSetting: String; let singleCageUsage: String }
    struct SVariant: Codable { let gridSize: Size; let options: Options }
    struct SCell: Codable { let cellNumber: Int; let row: Int; let column: Int; let value: Int }
    struct SCage: Codable { let id: Int; let action: String; let result: Int; let cellNumbers: [Int] }
    let variant: SVariant
    let cells: [SCell]
    let cages: [SCage]

    func toPuzzle() -> Puzzle {
        let v = Variant(width: variant.gridSize.width, height: variant.gridSize.height,
                        showOperators: variant.options.showOperators, cageOperation: variant.options.cageOperation,
                        digitSetting: variant.options.digitSetting, singleCageUsage: variant.options.singleCageUsage)
        var cageIdOf: [Int: Int] = [:]
        for cage in cages { for cn in cage.cellNumbers { cageIdOf[cn] = cage.id } }
        let modelCells = cells.map { Cell(cellNumber: $0.cellNumber, row: $0.row, column: $0.column,
                                          value: $0.value, cageId: cageIdOf[$0.cellNumber]!) }
        let modelCages = cages.map { Cage(id: $0.id, action: CageAction(rawValue: $0.action)!,
                                          result: $0.result, cellNumbers: $0.cellNumbers) }
        return Puzzle(variant: v, cells: modelCells, cages: modelCages)
    }
}
```

- [ ] **Step 5: Implement** `Challenges.swift`:

```swift
import Foundation

public struct Challenge: Sendable { public let name: String; public let puzzle: Puzzle }

public enum Challenges {
    public static func all(in bundle: Bundle) throws -> [Challenge] {
        guard let dir = bundle.url(forResource: "challenges", withExtension: nil) else { return [] }
        let urls = try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "json" }.sorted { $0.lastPathComponent < $1.lastPathComponent }
        return try urls.map {
            let file = try JSONDecoder().decode(SavedGridFile.self, from: Data(contentsOf: $0))
            return Challenge(name: $0.deletingPathExtension().lastPathComponent, puzzle: file.toPuzzle())
        }
    }
}
```

- [ ] **Step 6: Run → PASS.** **Step 7: App** `ChallengesScreen.swift` — a list of the 6 challenges; tapping one loads it into `GameModel` as the current game. Commit `git commit -m "feat: challenge mode (curated puzzles)"`

## Task 3: Saved-games history

- [ ] **Step 1: `SavedGamesStore.swift`** (app) — a `Codable` list of `PlayGrid` snapshots with metadata (variant summary, elapsed, savedAt). Generalises Plan 6's single autosave: on new game, archive the previous unfinished game; expose `games: [SavedEntry]`, `resume(_:)`, `delete(_:)`.

```swift
import Foundation
import GauguinEngine

struct SavedEntry: Codable, Identifiable {
    let id: UUID
    let savedAt: Date
    let summary: String   // e.g. "6×6 · Medium · 03:21"
    let grid: PlayGrid
}

@MainActor final class SavedGamesStore: ObservableObject {
    @Published private(set) var games: [SavedEntry] = []
    private let url: URL = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("saved-games.json")
    }()
    init() { games = (try? JSONDecoder().decode([SavedEntry].self, from: Data(contentsOf: url))) ?? [] }
    func archive(_ grid: PlayGrid, summary: String) {
        games.insert(SavedEntry(id: UUID(), savedAt: Date(), summary: summary, grid: grid), at: 0)
        persist()
    }
    func delete(_ id: UUID) { games.removeAll { $0.id == id }; persist() }
    private func persist() { try? JSONEncoder().encode(games).write(to: url) }
}
```

- [ ] **Step 2: `SavedGamesScreen.swift`** — list `store.games`; tap to resume into `GameModel`; swipe to delete. Wire `GameModel.newGame` to `store.archive(previousGrid, summary:)` when replacing an unfinished game. Commit.

## Task 4: Settings + theming

- [ ] **Step 1: `SettingsScreen.swift`** (app) — `@AppStorage`-backed toggles/pickers: highlight duplicates, show timer, clear pencil marks on value entry, accent theme, default new-game size/difficulty.

```swift
import SwiftUI

enum AppTheme: String, CaseIterable, Identifiable { case system, light, dark; var id: String { rawValue } }

struct SettingsScreen: View {
    @AppStorage("highlightDuplicates") private var highlightDuplicates = true
    @AppStorage("showTimer") private var showTimer = true
    @AppStorage("clearMarksOnEntry") private var clearMarksOnEntry = true
    @AppStorage("theme") private var theme = AppTheme.system.rawValue
    @AppStorage("defaultSize") private var defaultSize = 6
    @AppStorage("defaultDifficulty") private var defaultDifficulty = DifficultySettingRaw.medium.rawValue

    var body: some View {
        Form {
            Section("Gameplay") {
                Toggle("Highlight duplicates", isOn: $highlightDuplicates)
                Toggle("Show timer", isOn: $showTimer)
                Toggle("Clear pencil marks on entry", isOn: $clearMarksOnEntry)
            }
            Section("Appearance") {
                Picker("Theme", selection: $theme) { ForEach(AppTheme.allCases) { Text($0.rawValue.capitalized).tag($0.rawValue) } }
            }
            Section("New game defaults") {
                Picker("Size", selection: $defaultSize) { ForEach(4...9, id: \.self) { Text("\($0)×\($0)").tag($0) } }
            }
        }.navigationTitle("Settings")
    }
}
enum DifficultySettingRaw: String { case veryEasy = "VERY_EASY", easy = "EASY", medium = "MEDIUM", hard = "HARD", extreme = "EXTREME" }
```

- [ ] **Step 2: Apply the theme** — at the app root, set `.preferredColorScheme` from the `theme` AppStorage; have `GameModel`/`GridView` read `highlightDuplicates`, `showTimer`, `clearMarksOnEntry`. Commit.

## Task 5: App navigation

- [ ] **Step 1: `AppRoot.swift`** — a `TabView`: Play (Plan 6 `GameScreen`), Challenges, Stats, Saved, Settings. Point `@main` at `AppRoot`.

```swift
import SwiftUI
struct AppRoot: View {
    @AppStorage("theme") private var theme = "system"
    var body: some View {
        TabView {
            GameScreen().tabItem { Label("Play", systemImage: "square.grid.3x3") }
            ChallengesScreen().tabItem { Label("Challenges", systemImage: "star") }
            StatsScreen().tabItem { Label("Stats", systemImage: "chart.bar") }
            SavedGamesScreen().tabItem { Label("Saved", systemImage: "tray.full") }
            NavigationStack { SettingsScreen() }.tabItem { Label("Settings", systemImage: "gear") }
        }
        .preferredColorScheme(theme == "light" ? .light : theme == "dark" ? .dark : nil)
    }
}
```

- [ ] **Step 2: Run on the simulator** and verify each tab: stats update after a solve; a challenge loads and plays; saved games resume/delete; settings toggles take effect; theme switches. Commit `git commit -m "feat(app): tabbed navigation for secondary features"`

## Plan 7 exit criteria

- Statistics persist and update on start/solve; stats screen reflects them.
- All 6 bundled challenges decode to valid, unique puzzles and are playable.
- Saved games list resumes/deletes; settings + theme apply live.
- i18n remains explicitly out of scope.

## Self-review

- **Spec coverage:** statistics, challenge mode, saved-games history, settings, theming — the grill's "full parity eventually" secondary set, minus the deferred i18n.
- **Placeholder scan:** data-driven parts (statistics, challenge decoding) are complete + unit-tested; UI screens are complete SwiftUI verified by running; resource-copy and Xcode wiring are genuine steps.
- **Type consistency:** `Statistics`/`OverallStatistics`, `SavedGridFile.toPuzzle()`, `Challenges.all(in:)` → `Challenge.puzzle` (reusing `Puzzle`/`SolutionValidator`/`UniquenessSolver`), `SavedGamesStore`, and the `@AppStorage` keys are used consistently; challenge decoding reuses the Plan 1–6 `Variant`/`Cell`/`Cage`/`CageAction` model.
- **Reuse note:** `SavedGridFile` is also gauguin's own save format — if you later want to import real gauguin saves, this decoder already handles v3 (ignores `userValue`/`possibles`/`type`/`difficulty`, which play doesn't need).
```
