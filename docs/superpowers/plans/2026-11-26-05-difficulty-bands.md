# Gauguin iOS — Plan 5: Difficulty Bands & Generation Loop (Implementation Plan)

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:subagent-driven-development or superpowers:executing-plans. Checkbox steps. Prerequisite: Plans 2–3 (classical rating + square generator). **Not** dependent on Plan 4.

**Goal:** Map a grid's classical rating to a gauguin difficulty band (VERY_EASY…EXTREME) using gauguin's own per-variant thresholds, and generate grids into a requested band.

**Architecture:** gauguin selects the band from the **classical rating** (`Grid.ensureDifficultyCalculated()`), not the human solver: `GameDifficultyRater.difficulty(grid)` compares `classicalRating` against per-variant thresholds loaded from `difficulty-ratings.yml` (1415 entries). We bundle that same file, decode it, and reuse Plan 2's `ClassicalRating` + Plan 3's `Generator`. `DifficultyAwareGridCreator` just loops the generator until the band is wanted (or accepts any if the variant is unsupported / all bands requested).

**Tech Stack:** Swift 5.9 / XCTest; bundled JSON resource; Kotlin oracle (emit band per fixture).

**Fidelity notes:**
- `GameDifficultyRating.getDifficulty(value)`: `value >= extreme → EXTREME; >= hard → HARD; >= medium → MEDIUM; >= easy → EASY; else VERY_EASY`.
- The band key is `GameDifficultyVariant` = gridSize + showOperators + cageOperation + digitSetting + singleCageUsage (**excludes** difficultiesSetting). Match by equality; `isSupported` = a rating exists.
- `isWantedDifficulty`: if `difficultiesSetting == all` → accept; else if unsupported variant → accept; else `difficultyOfGrid(grid) in requested`.

**Files:**
- Create: `ios/GauguinEngine/Sources/GauguinEngine/DifficultySetting.swift`
- Create: `ios/GauguinEngine/Sources/GauguinEngine/DifficultyRating.swift`
- Create (copy from upstream): `ios/GauguinEngine/Sources/GauguinEngine/Resources/difficulty-ratings.yml`
- Modify: `ios/GauguinEngine/Package.swift` (bundle the resource in the library target)
- Modify: `ios/GauguinEngine/Sources/GauguinEngine/Generator.swift` (`generateInBand`)
- Modify: `fixtures/.../FixtureExporter.kt` (emit `difficultyBand`)
- Tests: `DifficultyRatingTests.swift`, `DifficultyBandParityTests.swift`, `GenerateInBandTests.swift`

---

## Task 1: Difficulty bands from the bundled thresholds

- [ ] **Step 1: Copy the thresholds resource** into the package and bundle it. Copy `gauguin-core/src/main/resources/org/piepmeyer/gauguin/difficulty/difficulty-ratings.yml` → `ios/GauguinEngine/Sources/GauguinEngine/Resources/difficulty-ratings.yml`. In `Package.swift`, give the library target `resources: [.copy("Resources/difficulty-ratings.yml")]`:

```swift
.target(name: "GauguinEngine", resources: [.copy("Resources/difficulty-ratings.yml")]),
```

- [ ] **Step 2: Write the failing test** `DifficultyRatingTests.swift` (uses the real 3×3 ALL/FIRST_ONE/FIXED thresholds: easy 1.39, medium 2.48, hard 3.18, extreme 3.47):

```swift
import XCTest
@testable import GauguinEngine

final class DifficultyRatingTests: XCTestCase {
    func testBandMapping() throws {
        let rater = try DifficultyRater()
        let v = Variant(width: 3, height: 3, showOperators: true, cageOperation: "OPERATIONS_ALL",
                        digitSetting: "FIRST_DIGIT_ONE", singleCageUsage: "FIXED_NUMBER")
        XCTAssertTrue(rater.isSupported(v))
        XCTAssertEqual(rater.band(for: v, classicalRating: 1.0), .veryEasy)
        XCTAssertEqual(rater.band(for: v, classicalRating: 2.5), .medium)
        XCTAssertEqual(rater.band(for: v, classicalRating: 3.18), .hard)
        XCTAssertEqual(rater.band(for: v, classicalRating: 3.47), .extreme)
    }
}
```

- [ ] **Step 3: Run → FAIL.**

- [ ] **Step 4: Implement** `DifficultySetting.swift`:

```swift
public enum DifficultySetting: String, Codable, Sendable, CaseIterable {
    case veryEasy = "VERY_EASY"
    case easy = "EASY"
    case medium = "MEDIUM"
    case hard = "HARD"
    case extreme = "EXTREME"
}
```

- [ ] **Step 5: Implement** `DifficultyRating.swift` (ports `GameDifficultyRating`/`GameDifficultyVariant`/`GameDifficultyLoader`/`GameDifficultyRater`):

```swift
import Foundation

struct DifficultyGridSize: Codable, Equatable { let width: Int; let height: Int }

struct DifficultyVariantKey: Codable, Equatable {
    let gridSize: DifficultyGridSize
    let showOperators: Bool
    let cageOperation: String
    let digitSetting: String
    let singleCageUsage: String

    init(_ v: Variant) {
        gridSize = DifficultyGridSize(width: v.width, height: v.height)
        showOperators = v.showOperators; cageOperation = v.cageOperation
        digitSetting = v.digitSetting; singleCageUsage = v.singleCageUsage
    }
}

struct GameDifficultyRating: Codable, Equatable {
    let variant: DifficultyVariantKey
    let thresholdEasy: Double
    let thresholdMedium: Double
    let thresholdHard: Double
    let thresholdExtreme: Double

    func band(_ value: Double) -> DifficultySetting {
        if value >= thresholdExtreme { return .extreme }
        if value >= thresholdHard { return .hard }
        if value >= thresholdMedium { return .medium }
        if value >= thresholdEasy { return .easy }
        return .veryEasy
    }
}

public struct DifficultyRater {
    private let byKey: [DifficultyVariantKey: GameDifficultyRating]

    public init(bundle: Bundle = .module) throws {
        let url = bundle.url(forResource: "difficulty-ratings", withExtension: "yml")!
        let ratings = try JSONDecoder().decode([GameDifficultyRating].self, from: Data(contentsOf: url))
        byKey = Dictionary(ratings.map { ($0.variant, $0) }, uniquingKeysWith: { a, _ in a })
    }

    func rating(for variant: Variant) -> GameDifficultyRating? { byKey[DifficultyVariantKey(variant)] }
    public func isSupported(_ variant: Variant) -> Bool { rating(for: variant) != nil }

    /// The band for a grid with the given classical rating, or nil if the variant is unsupported.
    public func band(for variant: Variant, classicalRating: Double) -> DifficultySetting? {
        rating(for: variant)?.band(classicalRating)
    }
}
```

- [ ] **Step 6: Run → PASS.** **Step 7: Commit** `git commit -m "feat(engine): difficulty bands from bundled thresholds"`

## Task 2: Band parity vs oracle

- [ ] **Step 1: Oracle emits the band.** In `FixtureExporter.kt`, add `val difficultyBand: String?` to the `FixtureGrid` DTO and set it in `toFixture()`:

```kotlin
    difficultyBand = GameDifficultyRatingService().difficultyOfGrid(this)?.name,
```
Mirror on the Swift `FixtureGrid`: `public let difficultyBand: String?` (optional). Regenerate: `./gradlew :fixtures:run`.

- [ ] **Step 2: Write the parity test** `DifficultyBandParityTests.swift`:

```swift
import XCTest
@testable import GauguinEngine

final class DifficultyBandParityTests: XCTestCase {
    func testBandMatchesOracle() throws {
        let rater = try DifficultyRater()
        let fixtures = try Fixtures.all(in: Bundle.module)
        for (i, grid) in fixtures.enumerated() {
            let oracle = grid.difficultyBand.flatMap(DifficultySetting.init(rawValue:))
            let mine = rater.band(for: grid.variant, classicalRating: grid.classicalRating)
            XCTAssertEqual(mine, oracle, "fixture #\(i) \(grid.variant.width)x\(grid.variant.height) \(grid.variant.digitSetting)")
        }
    }
}
```

- [ ] **Step 3: Run → PASS** (Swift band equals gauguin's for every fixture, supported and unsupported alike).
- [ ] **Step 4: Commit** `git commit -m "feat: difficulty band parity with oracle"`

## Task 3: Generate into a band

- [ ] **Step 1: Write the failing property test** `GenerateInBandTests.swift`:

```swift
import XCTest
@testable import GauguinEngine

final class GenerateInBandTests: XCTestCase {
    func testGeneratesIntoRequestedBandWhenSupported() throws {
        let rater = try DifficultyRater()
        var rng = SeededRNG(seed: 99)
        let target: DifficultySetting = .easy
        let puzzle = Generator.generateInBand(side: 5, digitSetting: .firstDigitOne,
            cageOperation: "OPERATIONS_ALL", singleCageUsage: "FIXED_NUMBER",
            bands: [target], rater: rater, using: &rng)
        XCTAssertNil(SolutionValidator.firstViolation(in: puzzle))
        XCTAssertEqual(UniquenessSolver.countSolutions(of: puzzle, limit: 2), 1)
        let rating = ClassicalRating.rating(for: puzzle.asFixture())
        if let band = rater.band(for: puzzle.variant, classicalRating: rating) {
            XCTAssertEqual(band, target)
        } // if unsupported, any grid is accepted — no assertion
    }
}
```

- [ ] **Step 2: Run → FAIL** (`generateInBand` / `asFixture` not found).

- [ ] **Step 3: Implement.** Add a tiny bridge so `ClassicalRating` (which takes a `FixtureGrid`) can rate a `Puzzle`, and the band-filtered generator:

```swift
public extension Puzzle {
    /// Wrap as a FixtureGrid (rating fields unused here) so ClassicalRating/Fixtures helpers apply.
    func asFixture() -> FixtureGrid {
        FixtureGrid(variant: variant, cells: cells, cages: cages, classicalRating: 0,
                    humanTrace: nil, difficultyBand: nil)
    }
}

public extension Generator {
    /// Generate until the grid's band is in `bands`. Accepts any grid when the variant is unsupported
    /// or `bands` covers all settings (mirrors DifficultyAwareGridCreator.isWantedDifficulty).
    static func generateInBand(side: Int, digitSetting: DigitSetting, cageOperation: String,
                               singleCageUsage: String, bands: Set<DifficultySetting>,
                               rater: DifficultyRater, using rng: inout SeededRNG) -> Puzzle {
        let acceptAny = bands.count == DifficultySetting.allCases.count
        while true {
            let puzzle = generateSquare(side: side, digitSetting: digitSetting, cageOperation: cageOperation,
                                        singleCageUsage: singleCageUsage, using: &rng)
            if acceptAny || !rater.isSupported(puzzle.variant) { return puzzle }
            let rating = ClassicalRating.rating(for: puzzle.asFixture())
            if let band = rater.band(for: puzzle.variant, classicalRating: rating), bands.contains(band) {
                return puzzle
            }
        }
    }
}
```

> Adjust `FixtureGrid` init call to match its current fields (Plan 4 added `humanTrace`; this plan added `difficultyBand`). If `ClassicalRating.rating(for:)` was left taking `FixtureGrid` in Plan 2, this bridge is enough; if you refactored it to take `Puzzle`, call it directly and drop `asFixture()`.

- [ ] **Step 4: Run → PASS.** (Generation for a narrow band on small grids may loop a while; raise the seed/side or widen `bands` if a test is slow.)
- [ ] **Step 5: Commit** `git commit -m "feat(engine): generate grids into a difficulty band"`

## Plan 5 exit criteria

- `DifficultyRater.band(for:classicalRating:)` equals gauguin's `difficultyOfGrid` for every fixture.
- `Generator.generateInBand(...)` returns valid, unique grids whose band is the requested one (for supported variants).

## Self-review

- **Spec coverage:** generation into difficulty bands using gauguin's exact thresholds; supported/unsupported handling matches `isWantedDifficulty`.
- **Placeholder scan:** complete code; the `asFixture()` bridge is a real shim with a noted alternative depending on how Plan 2 left `ClassicalRating`'s signature.
- **Type consistency:** `DifficultySetting`, `DifficultyRater.init(bundle:)`/`isSupported(_:)`/`band(for:classicalRating:)`, `Generator.generateInBand(...)` consistent across tests and callers; `FixtureGrid` field list kept in sync with Plans 2 & 4 (`classicalRating`, `humanTrace`, `difficultyBand`).
- **Dependency correction:** bands derive from the classical rating (Plan 2), confirmed from `GameDifficultyRater` — Plan 4's `humanDifficulty` is a separate, UI-displayed measure and is not required here.
```
