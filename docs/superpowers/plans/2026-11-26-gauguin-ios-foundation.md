# Gauguin iOS — Foundation & Parity Roadmap (Implementation Plan)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Stand up the parity test backbone for a from-scratch Swift port of gauguin — a Kotlin oracle that emits golden fixtures, a Swift engine package that consumes them, and a first real parity check (solution validation) — then sequence the rest of the port.

**Architecture:** This repo is a true fork of `meikpiep/gauguin`. The original Kotlin modules stay in-repo as a **test oracle** (see `docs/adr/0002-kotlin-oracle-for-parity.md`); the product is a new Swift/SwiftUI app that re-derives gauguin's engine to exact behavioural parity (`docs/adr/0001-rewrite-in-swift-not-kmp.md`). The oracle emits complete, solved grids as JSON; the Swift engine consumes **those exact grids** and must reproduce gauguin's outputs. Generation is validated by *properties* (unique solution, valid cages), not by matching RNG across languages.

**Tech Stack:** Kotlin/JVM + Gradle + kotlinx-serialization (oracle); Swift 5.9 + SwiftPM + XCTest (engine); SwiftUI (app, later). Glossary in `CONTEXT.md`.

---

## Roadmap (plan-of-plans)

This document fully details **Plan 1**. Plans 2–7 are scoped here and each becomes its own `docs/superpowers/plans/` document when reached — every one produces working, testable software on its own.

| Plan | Subsystem | Exit criterion | Status |
|------|-----------|----------------|--------|
| **1** | Oracle + fixture pipeline + Swift model + solution validation | `./gradlew :fixtures:run` emits grids; `swift test` validates every oracle solution | **Detailed below** |
| 2 | Variant model + **classical-rating** parity | Swift `classicalRating == oracle` for all variants (incl. exotic digit sets, rectangular, no-operator) | Detailed — `…-02-classical-rating-parity.md` |
| 3 | **Generator** (square) | Swift generator yields unique-solution grids honouring the variant (property tests) | Detailed — `…-03-dlx-generator.md` (+3b rectangular) |
| 4 | **Human solver** (~37 strategies) + `humanDifficulty` | Swift `humanDifficulty` + solved/nishio flags `== oracle`, gated per strategy by trace fixtures | Detailed — `…-04-human-solver.md` |
| 5 | **Generation loop** (difficulty bands) | Generating for a band lands the grid's **classical** rating in gauguin's threshold | Detailed — `…-05-difficulty-bands.md` |
| 6 | **SwiftUI app** | Playable: new-game variant picker, grid input, possibles, undo, save/resume, win | Detailed — `…-06-swiftui-app.md` |
| 7 | Secondary features | Stats, history, challenge mode, themes, settings (i18n deferred) | Detailed — `…-07-secondary-features.md` |

**Critical path to a playable app:** 1 → 2 → 3 → 5 → 6. Plan 4 (`humanDifficulty`) is a **side branch** — it's a separately displayed measure and is *not* what selects the difficulty band (bands use the classical rating from Plan 2). Plans 3 and 4 can proceed in parallel after Plan 1, since Plans 2 and 4 test against *oracle-emitted* grids, not Swift-generated ones.

## Shared conventions

- **Repo paths:** oracle harness in a new Gradle module `fixtures/`; Swift engine in `ios/GauguinEngine/` (SwiftPM package); the SwiftUI app (Plan 6) in `ios/GauguinApp/` (Xcode project depending on the package).
- **Fixtures live at** `ios/GauguinEngine/Tests/GauguinEngineTests/Fixtures/` so XCTest loads them via `Bundle.module`. The oracle writes there directly.
- **Build/run:** oracle `./gradlew :fixtures:run` (from repo root); engine `cd ios/GauguinEngine && swift test`. The Swift package targets `.macOS(.v14)` too, so `swift test` runs on the Mac with no simulator.
- **Git:** commit on `main` (per project convention), conventional-commit messages, one commit per task.

---

## Plan 1 — Oracle + fixture pipeline + Swift model + solution validation

**Files:**
- Modify: `settings.gradle.kts` (add `include(":fixtures")`)
- Create: `fixtures/build.gradle.kts`
- Create: `fixtures/src/main/kotlin/org/piepmeyer/gauguin/fixtures/FixtureExporter.kt`
- Create: `ios/GauguinEngine/Package.swift`
- Create: `ios/GauguinEngine/Sources/GauguinEngine/Model.swift`
- Create: `ios/GauguinEngine/Sources/GauguinEngine/Fixture.swift`
- Create: `ios/GauguinEngine/Sources/GauguinEngine/SolutionValidator.swift`
- Create: `ios/GauguinEngine/Tests/GauguinEngineTests/FixtureDecodingTests.swift`
- Create: `ios/GauguinEngine/Tests/GauguinEngineTests/SolutionValidationTests.swift`
- Create: `ios/GauguinEngine/Tests/GauguinEngineTests/Fixtures/` (populated by the oracle)

### Task 1: Scaffold the Kotlin oracle module

- [ ] **Step 1: Register the module.** Append to `settings.gradle.kts`:

```kotlin
include(":fixtures")
```

- [ ] **Step 2: Create `fixtures/build.gradle.kts`:**

```kotlin
plugins {
    kotlin("jvm")
    kotlin("plugin.serialization") version "2.0.20"
    application
}

dependencies {
    implementation(project(":gauguin-core"))
    implementation(libs.kotlin.serialization)
    implementation(libs.kotlin.coroutines.core)
}

application {
    mainClass.set("org.piepmeyer.gauguin.fixtures.FixtureExporterKt")
}

kotlin {
    jvmToolchain(21)
}
```

- [ ] **Step 3: Create a stub `fixtures/src/main/kotlin/org/piepmeyer/gauguin/fixtures/FixtureExporter.kt`:**

```kotlin
package org.piepmeyer.gauguin.fixtures

fun main() {
    println("oracle: ok")
}
```

- [ ] **Step 4: Run it to verify the module wiring.**

Run: `./gradlew :fixtures:run`
Expected: build succeeds, prints `oracle: ok`.

- [ ] **Step 5: Commit.**

```bash
git add settings.gradle.kts fixtures && git commit -m "build: add fixtures oracle module"
```

### Task 2: Emit grid fixtures from gauguin

- [ ] **Step 1: Replace `FixtureExporter.kt` with the exporter:**

```kotlin
package org.piepmeyer.gauguin.fixtures

import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import org.piepmeyer.gauguin.creation.GridCreator
import org.piepmeyer.gauguin.difficulty.GridDifficultyCalculator
import org.piepmeyer.gauguin.grid.Grid
import org.piepmeyer.gauguin.grid.GridSize
import org.piepmeyer.gauguin.options.GameOptionsVariant
import org.piepmeyer.gauguin.options.GameVariant
import java.io.File

@Serializable
data class FixtureVariant(
    val width: Int,
    val height: Int,
    val showOperators: Boolean,
    val cageOperation: String,
    val digitSetting: String,
    val singleCageUsage: String,
)

@Serializable
data class FixtureCell(
    val cellNumber: Int,
    val row: Int,
    val column: Int,
    val value: Int,
    val cageId: Int,
)

@Serializable
data class FixtureCage(
    val id: Int,
    val action: String,
    val result: Int,
    val cellNumbers: List<Int>,
)

@Serializable
data class FixtureGrid(
    val variant: FixtureVariant,
    val cells: List<FixtureCell>,
    val cages: List<FixtureCage>,
    val classicalRating: Double,
)

private fun Grid.toFixture(): FixtureGrid =
    FixtureGrid(
        variant =
            FixtureVariant(
                width = variant.width,
                height = variant.height,
                showOperators = variant.options.showOperators,
                cageOperation = variant.options.cageOperation.name,
                digitSetting = variant.options.digitSetting.name,
                singleCageUsage = variant.options.singleCageUsage.name,
            ),
        cells = cells.map { FixtureCell(it.cellNumber, it.row, it.column, it.value, it.cage().id) },
        cages = cages.map { c -> FixtureCage(c.id, c.action.name, c.result, c.cells.map { it.cellNumber }) },
        classicalRating = GridDifficultyCalculator(this).calculate(),
    )

fun main() {
    val outDir = File("ios/GauguinEngine/Tests/GauguinEngineTests/Fixtures")
    outDir.mkdirs()
    val json = Json { prettyPrint = true }

    val squareSizes = listOf(4, 6, 9)
    var index = 0
    for (side in squareSizes) {
        repeat(10) {
            val variant = GameVariant(GridSize(side, side), GameOptionsVariant.createClassic())
            val grid = GridCreator(variant).createRandomizedGridWithCages()
            File(outDir, "grid_${side}x${side}_${index}.json").writeText(json.encodeToString(grid.toFixture()))
            index++
        }
    }
    println("Wrote $index fixtures to ${outDir.absolutePath}")
}
```

- [ ] **Step 2: Run the exporter.**

Run: `./gradlew :fixtures:run`
Expected: prints `Wrote 30 fixtures ...`. If a `KoinApplication has not been started` error appears, the generator needs DI at runtime — wrap `main`'s body in `org.koin.core.context.startKoin { modules(org.piepmeyer.gauguin.GauguinCoreModule().module) }` (the Koin module declared in `gauguin-core`) and retry.

- [ ] **Step 3: Eyeball one fixture for shape.**

Run: `head -40 ios/GauguinEngine/Tests/GauguinEngineTests/Fixtures/grid_6x6_10.json`
Expected: JSON with `variant`, `cells` (each with `value` and `cageId`), `cages` (each with `action`, `result`, `cellNumbers`), and a `classicalRating` double.

- [ ] **Step 4: Commit.**

```bash
git add fixtures ios/GauguinEngine/Tests/GauguinEngineTests/Fixtures && git commit -m "feat(oracle): export solved grid fixtures with classical rating"
```

### Task 3: Swift package + Codable fixture model

- [ ] **Step 1: Create `ios/GauguinEngine/Package.swift`:**

```swift
// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "GauguinEngine",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "GauguinEngine", targets: ["GauguinEngine"]),
    ],
    targets: [
        .target(name: "GauguinEngine"),
        .testTarget(
            name: "GauguinEngineTests",
            dependencies: ["GauguinEngine"],
            resources: [.copy("Fixtures")]
        ),
    ]
)
```

- [ ] **Step 2: Write the failing decode test** at `ios/GauguinEngine/Tests/GauguinEngineTests/FixtureDecodingTests.swift`:

```swift
import XCTest
@testable import GauguinEngine

final class FixtureDecodingTests: XCTestCase {
    func testDecodesMinimalFixture() throws {
        let jsonText = """
        {
          "variant": {"width":2,"height":2,"showOperators":true,
                      "cageOperation":"OPERATIONS_ALL","digitSetting":"FIRST_DIGIT_ONE",
                      "singleCageUsage":"FIXED_NUMBER"},
          "cells": [
            {"cellNumber":0,"row":0,"column":0,"value":1,"cageId":0},
            {"cellNumber":1,"row":0,"column":1,"value":2,"cageId":0},
            {"cellNumber":2,"row":1,"column":0,"value":2,"cageId":1},
            {"cellNumber":3,"row":1,"column":1,"value":1,"cageId":1}
          ],
          "cages": [
            {"id":0,"action":"ACTION_ADD","result":3,"cellNumbers":[0,1]},
            {"id":1,"action":"ACTION_ADD","result":3,"cellNumbers":[2,3]}
          ],
          "classicalRating": 1.0
        }
        """
        let fixture = try JSONDecoder().decode(FixtureGrid.self, from: Data(jsonText.utf8))
        XCTAssertEqual(fixture.variant.width, 2)
        XCTAssertEqual(fixture.cells.count, 4)
        XCTAssertEqual(fixture.cages.first?.action, .add)
        XCTAssertEqual(fixture.cages[0].cellNumbers, [0, 1])
    }
}
```

- [ ] **Step 3: Run it to verify it fails.**

Run: `cd ios/GauguinEngine && swift test --filter FixtureDecodingTests`
Expected: FAIL — `cannot find 'FixtureGrid' in scope`.

- [ ] **Step 4: Create the model** at `ios/GauguinEngine/Sources/GauguinEngine/Model.swift`:

```swift
public enum CageAction: String, Codable, Sendable {
    case none = "ACTION_NONE"
    case add = "ACTION_ADD"
    case subtract = "ACTION_SUBTRACT"
    case multiply = "ACTION_MULTIPLY"
    case divide = "ACTION_DIVIDE"
    case singleAllPossibles = "ACTION_SINGLE_ALL_POSSIBLES"
}

public struct Variant: Codable, Sendable, Equatable {
    public let width: Int
    public let height: Int
    public let showOperators: Bool
    public let cageOperation: String
    public let digitSetting: String
    public let singleCageUsage: String
}

public struct Cell: Codable, Sendable, Equatable {
    public let cellNumber: Int
    public let row: Int
    public let column: Int
    public let value: Int
    public let cageId: Int
}

public struct Cage: Codable, Sendable, Equatable {
    public let id: Int
    public let action: CageAction
    public let result: Int
    public let cellNumbers: [Int]
}
```

- [ ] **Step 5: Create the fixture envelope** at `ios/GauguinEngine/Sources/GauguinEngine/Fixture.swift`:

```swift
import Foundation

public struct FixtureGrid: Codable, Sendable, Equatable {
    public let variant: Variant
    public let cells: [Cell]
    public let cages: [Cage]
    public let classicalRating: Double
}

public enum Fixtures {
    /// All fixture grids bundled with the test target.
    public static func all(in bundle: Bundle) throws -> [FixtureGrid] {
        guard let dir = bundle.url(forResource: "Fixtures", withExtension: nil) else {
            return []
        }
        let urls = try FileManager.default
            .contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "json" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
        let decoder = JSONDecoder()
        return try urls.map { try decoder.decode(FixtureGrid.self, from: Data(contentsOf: $0)) }
    }
}
```

- [ ] **Step 6: Run the decode test to verify it passes.**

Run: `cd ios/GauguinEngine && swift test --filter FixtureDecodingTests`
Expected: PASS.

- [ ] **Step 7: Commit.**

```bash
git add ios/GauguinEngine/Package.swift ios/GauguinEngine/Sources ios/GauguinEngine/Tests/GauguinEngineTests/FixtureDecodingTests.swift && git commit -m "feat(engine): Codable fixture model + decoding test"
```

### Task 4: Solution validator (first real parity check)

The validator encodes KenKen's invariants exactly as gauguin's cage maths do (`GridCage.kt`): a solved grid must have each row and column digit-distinct over one shared digit set, and each cage's `value`s must satisfy its action/result. Running it over *every* oracle-emitted grid proves the oracle, the fixture contract, and the Swift model all line up — and that our understanding of the maths matches gauguin's.

- [ ] **Step 1: Write the failing validator test** at `ios/GauguinEngine/Tests/GauguinEngineTests/SolutionValidationTests.swift`:

```swift
import XCTest
@testable import GauguinEngine

final class SolutionValidationTests: XCTestCase {
    func testHandBuiltSolvedGridValidates() throws {
        // 2x2: rows/cols are permutations of {1,2}; both cages ADD to 3.
        let grid = FixtureGrid(
            variant: Variant(width: 2, height: 2, showOperators: true,
                             cageOperation: "OPERATIONS_ALL", digitSetting: "FIRST_DIGIT_ONE",
                             singleCageUsage: "FIXED_NUMBER"),
            cells: [
                Cell(cellNumber: 0, row: 0, column: 0, value: 1, cageId: 0),
                Cell(cellNumber: 1, row: 0, column: 1, value: 2, cageId: 0),
                Cell(cellNumber: 2, row: 1, column: 0, value: 2, cageId: 1),
                Cell(cellNumber: 3, row: 1, column: 1, value: 1, cageId: 1),
            ],
            cages: [
                Cage(id: 0, action: .add, result: 3, cellNumbers: [0, 1]),
                Cage(id: 1, action: .add, result: 3, cellNumbers: [2, 3]),
            ],
            classicalRating: 1.0
        )
        XCTAssertNil(SolutionValidator.firstViolation(in: grid))
    }

    func testEveryOracleFixtureHasValidSolution() throws {
        let fixtures = try Fixtures.all(in: Bundle.module)
        XCTAssertGreaterThanOrEqual(fixtures.count, 30, "run `./gradlew :fixtures:run` first")
        for (i, grid) in fixtures.enumerated() {
            XCTAssertNil(SolutionValidator.firstViolation(in: grid), "fixture #\(i) invalid")
        }
    }
}
```

- [ ] **Step 2: Run it to verify it fails.**

Run: `cd ios/GauguinEngine && swift test --filter SolutionValidationTests`
Expected: FAIL — `cannot find 'SolutionValidator' in scope`.

- [ ] **Step 3: Implement** `ios/GauguinEngine/Sources/GauguinEngine/SolutionValidator.swift`:

```swift
public enum SolutionValidator {
    /// Returns a human-readable description of the first invariant violated, or nil if the solution is valid.
    public static func firstViolation(in grid: FixtureGrid) -> String? {
        let byNumber = Dictionary(uniqueKeysWithValues: grid.cells.map { ($0.cellNumber, $0) })

        // 1. Latin-square: every row and every column is distinct and shares one digit set.
        let digitSet = Set(grid.cells.map(\.value))
        for row in 0..<grid.variant.height {
            let values = grid.cells.filter { $0.row == row }.map(\.value)
            if Set(values).count != values.count { return "row \(row) has a duplicate digit" }
            if Set(values) != digitSet { return "row \(row) digit set mismatch" }
        }
        for col in 0..<grid.variant.width {
            let values = grid.cells.filter { $0.column == col }.map(\.value)
            if Set(values).count != values.count { return "column \(col) has a duplicate digit" }
            if Set(values) != digitSet { return "column \(col) digit set mismatch" }
        }

        // 2. Cage maths (mirrors GridCage.kt).
        for cage in grid.cages {
            let values = cage.cellNumbers.compactMap { byNumber[$0]?.value }
            if values.count != cage.cellNumbers.count { return "cage \(cage.id) references a missing cell" }
            if !cageSatisfied(cage.action, values: values, result: cage.result) {
                return "cage \(cage.id) maths fail: \(cage.action) \(values) != \(cage.result)"
            }
        }
        return nil
    }

    private static func cageSatisfied(_ action: CageAction, values: [Int], result: Int) -> Bool {
        switch action {
        case .none, .singleAllPossibles:
            return values.count == 1 && values[0] == result
        case .add:
            return values.reduce(0, +) == result
        case .multiply:
            return values.reduce(1, *) == result
        case .subtract:
            guard values.count == 2 else { return false }
            return abs(values[0] - values[1]) == result
        case .divide:
            guard values.count == 2 else { return false }
            let hi = max(values[0], values[1]), lo = min(values[0], values[1])
            return lo != 0 && hi % lo == 0 && hi / lo == result
        }
    }
}
```

- [ ] **Step 4: Ensure fixtures are present, then run the tests.**

Run: `./gradlew :fixtures:run && cd ios/GauguinEngine && swift test --filter SolutionValidationTests`
Expected: PASS (both tests). If `testEveryOracleFixtureHasValidSolution` reports 0 fixtures, the resource bundle didn't pick them up — confirm files exist under `Tests/GauguinEngineTests/Fixtures/` and re-run `swift test`.

- [ ] **Step 5: Run the whole suite.**

Run: `cd ios/GauguinEngine && swift test`
Expected: all tests PASS.

- [ ] **Step 6: Commit.**

```bash
git add ios/GauguinEngine/Sources/GauguinEngine/SolutionValidator.swift ios/GauguinEngine/Tests && git commit -m "feat(engine): solution validator passing over all oracle fixtures"
```

### Plan 1 exit criteria

- `./gradlew :fixtures:run` emits ≥30 grid fixtures into the Swift test resources.
- `swift test` is green: the Codable model round-trips the oracle's JSON and **every** oracle solution passes Swift's independent validator.
- The pipeline (oracle → fixture → Swift → assertion) is proven end-to-end, ready for numeric parity in Plan 2.

---

## Plan 2 — Variant model + classical-rating parity (outline)

First numeric parity, and it needs no solver. `classicalRating = ln(∏ cages → |possibleCombinations(cage)|)` (`GridDifficultyCalculator.kt`).

- **Port:** `DigitSetting` (all 7 sequences — read `options/DigitSetting.kt` for the exact Fibonacci/Padovan/minus-two lists), `GridCageOperation`, `SingleCageUsage`; `GridSingleCageCreator.possibleCombinations` incl. every operation creator (`creation/cage/operation/*`) **and** no-operator mode; `GridDifficultyCalculator`.
- **Oracle change:** extend the exporter's variant matrix to cover all digit settings, cage operations, single-cage usages, `showOperators=false`, and rectangular sizes.
- **Exit:** for every emitted fixture, Swift `classicalRating` equals the oracle's to full `Double` precision (`XCTAssertEqual(_, _, accuracy: 1e-9)`), across the full variant matrix.

## Plan 3 — DLX generator (outline)

- **Port:** `creation/dlx/*` (Dancing Links / Algorithm X), `GridRandomizer`, `GridCageCreator` + operation creators, `GridCageType`/lookup. Supply a Swift PRNG (generation parity is **property-based**, not seed-matched across languages).
- **Exit:** generated grids (a) have a unique solution (verify via the DLX solver), (b) pass `SolutionValidator`, (c) honour the requested variant. No oracle equality required.

## Plan 4 — Human solver + `humanDifficulty` (outline)

The core of the port — the ~37 strategies in `HumanSolverStrategies` (weights 2…350, in solve order), plus `HumanSolver`'s aggregation into `HumanSolverResult(success, usedNishio, difficulty)`.

- **Oracle change:** emit a **per-strategy trace** per solve — ordered `[{strategyName, difficultyWeight, changedCellNumbers}]` — plus the final `humanDifficulty`, `solvedViaHumanDifficulty`, `solvedViaHumanDifficultyIncludingNishio` (`HumanDifficultyCalculatorImpl.kt`).
- **Port, strategy by strategy in registry order:** each gated by a test asserting the Swift strategy fires on exactly the fixtures/steps the trace says it does and changes the same cells. Then port the solver loop + difficulty aggregation.
- **Likely split:** 4a (possibles cache + cheap strategies up to NakedQuartet), 4b (sum/min-max/odd-even/X-Y-wing), 4c (Nishio + aggregation + flags).
- **Exit:** Swift `humanDifficulty` and both flags equal the oracle for every fixture, with per-strategy traces matching.

## Plan 5 — Generation loop / difficulty bands (outline)

- **Port:** `DifficultyAwareGridCreator` + `GameDifficultyRater`/thresholds (`difficulty/GameDifficulty*`) mapping `humanDifficulty` → `DifficultySetting` band.
- **Exit:** requesting a band yields grids whose `humanDifficulty` falls in gauguin's threshold for that band.

## Plan 6 — SwiftUI app (outline)

- **Build:** `ios/GauguinApp` Xcode project depending on `GauguinEngine`. Grid rendered with SwiftUI `Canvas` (cage borders, pencil-marked possibles, selection); cell selection + value/possibles entry; new-game variant picker; undo; save/resume (Codable); timer; win detection. Native HIG, not a Material clone (engine parity ≠ UI parity).
- **Exit:** a playable game on an iPhone simulator/device, end to end.

## Plan 7 — Secondary features (outline)

Statistics, history, challenge mode, themes, settings. **i18n/localization deferred** (gauguin uses Weblate; out of scope for a personal build).

---

## Self-review

- **Spec coverage:** every grill decision maps to a plan — rewrite-in-Swift (all plans), full engine incl. ~37 strategies (Plan 4), full variant parity (Plan 2), oracle+traces (Plans 1 & 4), SwiftUI (Plan 6), personal-scope feature set (Plan 7, i18n deferred).
- **Placeholder scan:** Plan 1 contains complete, runnable code and exact commands; Plans 2–7 are deliberately outlines (each spawns its own detailed plan) and name the exact source files to port rather than faking their internals.
- **Type consistency:** `FixtureGrid`/`Variant`/`Cell`/`Cage`/`CageAction` names and fields match between the Kotlin exporter DTOs, the Swift Codable model, and both test files; `SolutionValidator.firstViolation(in:)` is used exactly as defined.
