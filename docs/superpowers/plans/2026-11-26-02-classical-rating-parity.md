# Gauguin iOS — Plan 2: Classical-Rating Parity (Implementation Plan)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Prerequisite: Plan 1 complete (oracle + `GauguinEngine` package + fixtures).

**Goal:** Reproduce gauguin's `classicalRating` exactly in Swift — the first numeric parity — across the full variant matrix (all 7 digit settings, all cage operations, single-cage usages, operator and no-operator mode, rectangular grids).

**Architecture:** `classicalRating = ln(∏ cages |possibleCombinations(cage)|)` (`GridDifficultyCalculator.kt`). We port gauguin's combination enumerators (`GridSingleCageCreator` + `creation/cage/operation/*`) to a Swift `CombinationCounter`, deriving the per-cage positional constraint directly from cell row/column (equivalent to `GridCageType.satisfiesConstraints`, verified), and assert the Swift rating equals the oracle's for every fixture.

**Tech Stack:** Swift 5.9 / XCTest (engine); Kotlin oracle (matrix extension).

**Key fidelity notes (from reading the source):**
- Enumerators return gauguin `Set<IntArray>` with **identity** semantics, but every path produces a distinct content tuple, so the count equals the number of valid ordered tuples (verified per creator). Only no-operator ≥3 cells dedups by **content** (explicit `contentEquals` merge of add ∪ mult).
- `possibleDigits = digitSetting.numbers.take(max(w,h))`; `maximumDigit = numbers[max(w,h)-1]`; multiplication uses `possibleNonZeroDigits` for non-zero targets.
- The positional constraint is generic: for cage cells `i,j`, if they share a row or column, their digits must differ. (Spot-checked against `SQUARE`, `ANGLE_RIGHT_BOTTOM`, `TETRIS_HORIZONTAL_LEFT_TOP`, `L_HORIZONTAL_SHORT_RIGHT_TOP`, `DOUBLE_HORIZONTAL` — all match. The end-to-end parity test in Task 3+ is the backstop if any bespoke predicate differs.)
- `Double` product replaces gauguin's `BigInteger` — within 1e-9 for these magnitudes (no overflow: worst ~1e108 ≪ Double max).

**Files:**
- Create: `ios/GauguinEngine/Sources/GauguinEngine/DigitSetting.swift`
- Create: `ios/GauguinEngine/Sources/GauguinEngine/CombinationCounter.swift`
- Create: `ios/GauguinEngine/Sources/GauguinEngine/ClassicalRating.swift`
- Create: `ios/GauguinEngine/Tests/GauguinEngineTests/DigitSettingTests.swift`
- Create: `ios/GauguinEngine/Tests/GauguinEngineTests/CombinationCounterTests.swift`
- Create: `ios/GauguinEngine/Tests/GauguinEngineTests/ClassicalRatingParityTests.swift`
- Modify: `fixtures/src/main/kotlin/org/piepmeyer/gauguin/fixtures/FixtureExporter.kt` (Tasks 4–5)

---

## Task 1: Port `DigitSetting`

- [ ] **Step 1: Write the failing test** at `ios/GauguinEngine/Tests/GauguinEngineTests/DigitSettingTests.swift`:

```swift
import XCTest
@testable import GauguinEngine

final class DigitSettingTests: XCTestCase {
    func testPossibleDigitsAndMaximum() {
        // amountOfNumbers = max(width, height); 6x6 -> 6.
        XCTAssertEqual(DigitSetting.firstDigitOne.possibleDigits(amountOfNumbers: 6), [1, 2, 3, 4, 5, 6])
        XCTAssertEqual(DigitSetting.firstDigitOne.maximumDigit(amountOfNumbers: 6), 6)
        XCTAssertEqual(DigitSetting.primeNumbers.possibleDigits(amountOfNumbers: 6), [1, 2, 3, 5, 7, 11])
        XCTAssertEqual(DigitSetting.firstDigitMinusFive.possibleDigits(amountOfNumbers: 6), [-5, -4, -3, -2, -1, 0])
        XCTAssertEqual(DigitSetting.padovanSequence.possibleDigits(amountOfNumbers: 4), [1, 2, 3, 4])
    }
}
```

- [ ] **Step 2: Run it to verify it fails.**

Run: `cd ios/GauguinEngine && swift test --filter DigitSettingTests`
Expected: FAIL — `cannot find 'DigitSetting' in scope`.

- [ ] **Step 3: Implement** `ios/GauguinEngine/Sources/GauguinEngine/DigitSetting.swift` (sequences copied verbatim from `options/DigitSetting.kt`):

```swift
public enum DigitSetting: String, Codable, Sendable, CaseIterable {
    case firstDigitOne = "FIRST_DIGIT_ONE"
    case firstDigitZero = "FIRST_DIGIT_ZERO"
    case primeNumbers = "PRIME_NUMBERS"
    case fibonacciSequence = "FIBONACCI_SEQUENCE"
    case padovanSequence = "PADOVAN_SEQUENCE"
    case firstDigitMinusTwo = "FIRST_DIGIT_MINUS_TWO"
    case firstDigitMinusFive = "FIRST_DIGIT_MINUS_FIVE"

    /// Ordered digit universe — mirrors gauguin's DigitSetting.numbers.
    public var numbers: [Int] {
        switch self {
        case .firstDigitOne: return Array(1...12)
        case .firstDigitZero: return Array(0...11)
        case .primeNumbers: return [1, 2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31]
        case .fibonacciSequence: return [1, 2, 3, 5, 8, 13, 21, 34, 55, 89, 144, 233]
        case .padovanSequence: return [1, 2, 3, 4, 5, 7, 9, 12, 16, 21, 28, 37]
        case .firstDigitMinusTwo: return Array(-2...9)
        case .firstDigitMinusFive: return Array(-5...6)
        }
    }

    public func possibleDigits(amountOfNumbers n: Int) -> [Int] { Array(numbers.prefix(n)) }
    public func maximumDigit(amountOfNumbers n: Int) -> Int { numbers[n - 1] }
}
```

- [ ] **Step 4: Run it to verify it passes.**

Run: `cd ios/GauguinEngine && swift test --filter DigitSettingTests`
Expected: PASS.

- [ ] **Step 5: Commit.**

```bash
git add ios/GauguinEngine/Sources/GauguinEngine/DigitSetting.swift ios/GauguinEngine/Tests/GauguinEngineTests/DigitSettingTests.swift && git commit -m "feat(engine): port DigitSetting sequences"
```

## Task 2: Port `CombinationCounter` (operator mode)

- [ ] **Step 1: Write the failing test** at `ios/GauguinEngine/Tests/GauguinEngineTests/CombinationCounterTests.swift`:

```swift
import XCTest
@testable import GauguinEngine

final class CombinationCounterTests: XCTestCase {
    private let sameRowTwoCells = [(row: 0, column: 0), (row: 0, column: 1)]

    func testAddTwoCellsDistinct() {
        // digits 1..3, target 3, cells share a row -> {(1,2),(2,1)} = 2.
        let n = CombinationCounter.count(action: .add, result: 3, cellPositions: sameRowTwoCells,
                                         showOperators: true, digits: [1, 2, 3], maximumDigit: 3)
        XCTAssertEqual(n, 2)
    }

    func testSubtractTwoCells() {
        // |a-b| == 1 over 1..3 -> (1,2),(2,1),(2,3),(3,2) = 4.
        let n = CombinationCounter.count(action: .subtract, result: 1, cellPositions: sameRowTwoCells,
                                         showOperators: true, digits: [1, 2, 3], maximumDigit: 3)
        XCTAssertEqual(n, 4)
    }

    func testSingleAndNone() {
        let single = CombinationCounter.count(action: .singleAllPossibles, result: 0,
                                              cellPositions: [(0, 0)], showOperators: true,
                                              digits: [1, 2, 3, 4], maximumDigit: 4)
        XCTAssertEqual(single, 4)
        let none = CombinationCounter.count(action: .none, result: 2, cellPositions: [(0, 0)],
                                            showOperators: true, digits: [1, 2, 3, 4], maximumDigit: 4)
        XCTAssertEqual(none, 1)
    }
}
```

- [ ] **Step 2: Run it to verify it fails.**

Run: `cd ios/GauguinEngine && swift test --filter CombinationCounterTests`
Expected: FAIL — `cannot find 'CombinationCounter' in scope`.

- [ ] **Step 3: Implement** `ios/GauguinEngine/Sources/GauguinEngine/CombinationCounter.swift`:

```swift
public enum CombinationCounter {
    /// Count of digit-combinations gauguin's GridSingleCageCreator enumerates for a cage.
    /// `cellPositions` are the cage's cells in cage order.
    public static func count(
        action: CageAction,
        result: Int,
        cellPositions: [(row: Int, column: Int)],
        showOperators: Bool,
        digits: [Int],
        maximumDigit: Int
    ) -> Int {
        let n = cellPositions.count
        let digitSet = Set(digits)
        let nonZero = digits.filter { $0 != 0 }
        let constraint = positionConstraint(cellPositions)

        if !showOperators {
            return noOperatorCount(result: result, n: n, digits: digits, nonZero: nonZero,
                                   maximumDigit: maximumDigit, digitSet: digitSet, constraint: constraint)
        }
        switch action {
        case .none: return 1
        case .singleAllPossibles: return digits.count
        case .subtract: return subtractCount(result: result, digits: digits)
        case .divide: return divideCount(result: result, digits: digits, digitSet: digitSet)
        case .add: return addAssignments(target: result, n: n, digits: digits, constraint: constraint).count
        case .multiply: return multiplyAssignments(target: result, n: n, digits: digits,
                                                    nonZero: nonZero, constraint: constraint).count
        }
    }

    // MARK: Positional constraint (mirrors GridCageType.satisfiesConstraints)

    private static func positionConstraint(_ pos: [(row: Int, column: Int)]) -> ([Int]) -> Bool {
        var pairs: [(Int, Int)] = []
        for i in 0..<pos.count {
            for j in (i + 1)..<pos.count where pos[i].row == pos[j].row || pos[i].column == pos[j].column {
                pairs.append((i, j))
            }
        }
        return { a in pairs.allSatisfy { a[$0.0] != a[$0.1] } }
    }

    // MARK: Operator-mode enumerators (mirror creation/cage/operation/*)

    private static func addAssignments(target: Int, n: Int, digits: [Int], constraint: ([Int]) -> Bool) -> [[Int]] {
        var cur = Array(repeating: 0, count: n)
        var out: [[Int]] = []
        func go(_ cells: Int, _ remaining: Int) {
            if cells == 1 {
                if digits.contains(remaining) { cur[0] = remaining; if constraint(cur) { out.append(cur) } }
                return
            }
            for d in digits { cur[cells - 1] = d; go(cells - 1, remaining - d) }
        }
        go(n, target)
        return out
    }

    private static func multiplyAssignments(target: Int, n: Int, digits: [Int], nonZero: [Int],
                                            constraint: ([Int]) -> Bool) -> [[Int]] {
        target == 0
            ? multiplyZeroAssignments(n: n, digits: digits, constraint: constraint)
            : multiplyNonZeroAssignments(target: target, n: n, nonZero: nonZero, constraint: constraint)
    }

    private static func multiplyNonZeroAssignments(target: Int, n: Int, nonZero: [Int],
                                                   constraint: ([Int]) -> Bool) -> [[Int]] {
        var cur = Array(repeating: 0, count: n)
        var out: [[Int]] = []
        func go(_ cells: Int, _ remaining: Int) {
            if cells == 1 {
                if nonZero.contains(remaining) { cur[0] = remaining; if constraint(cur) { out.append(cur) } }
                return
            }
            for d in nonZero where remaining % d == 0 { cur[cells - 1] = d; go(cells - 1, remaining / d) }
        }
        go(n, target)
        return out
    }

    private static func multiplyZeroAssignments(n: Int, digits: [Int], constraint: ([Int]) -> Bool) -> [[Int]] {
        var cur = Array(repeating: 0, count: n)
        var out: [[Int]] = []
        func go(_ cells: Int, _ zeroPresent: Bool) {
            if cells == 1 && !zeroPresent {
                cur[0] = 0; if constraint(cur) { out.append(cur) }; return
            }
            for d in digits {
                cur[cells - 1] = d
                if cells == 1 {
                    if constraint(cur) { out.append(cur) }
                } else if d == 0 {
                    go(cells - 1, true)
                } else {
                    go(cells - 1, zeroPresent)
                }
            }
        }
        go(n, false)
        return out
    }

    private static func subtractCount(result: Int, digits: [Int]) -> Int {
        var count = 0
        for a in digits { for b in digits where abs(a - b) == result { count += 1 } }
        return count
    }

    private static func divideCount(result: Int, digits: [Int], digitSet: Set<Int>) -> Int {
        var count = 0
        for digit in digits where result == 0 || digit % result == 0 {
            let other = result == 0 ? 0 : digit / result
            if digit != other && digitSet.contains(other) { count += 2 } // adds (a,b) and (b,a)
        }
        return count
    }

    // MARK: No-operator mode (mirrors possibleCombinationsNoOperator)

    private static func noOperatorCount(result: Int, n: Int, digits: [Int], nonZero: [Int],
                                        maximumDigit: Int, digitSet: Set<Int>, constraint: ([Int]) -> Bool) -> Int {
        if n == 1 { return 1 }
        if n == 2 { return noOperatorTwoCellCount(result: result, digits: digits,
                                                  maximumDigit: maximumDigit, digitSet: digitSet) }
        // n >= 3: add-combos UNION mult-combos, deduped by content.
        var union = Set(addAssignments(target: result, n: n, digits: digits, constraint: constraint))
        for m in multiplyAssignments(target: result, n: n, digits: digits, nonZero: nonZero, constraint: constraint) {
            union.insert(m)
        }
        return union.count
    }

    private static func noOperatorTwoCellCount(result: Int, digits: [Int],
                                               maximumDigit: Int, digitSet: Set<Int>) -> Int {
        var count = 0
        for i1 in digits where i1 + 1 <= maximumDigit {
            for i2 in (i1 + 1)...maximumDigit where digitSet.contains(i2) &&
                (i2 - i1 == result || i1 - i2 == result || result * i1 == i2 ||
                 result * i2 == i1 || i1 + i2 == result || i1 * i2 == result) {
                count += 2 // adds (i1,i2) and (i2,i1)
            }
        }
        return count
    }
}
```

- [ ] **Step 4: Run it to verify it passes.**

Run: `cd ios/GauguinEngine && swift test --filter CombinationCounterTests`
Expected: PASS.

- [ ] **Step 5: Commit.**

```bash
git add ios/GauguinEngine/Sources/GauguinEngine/CombinationCounter.swift ios/GauguinEngine/Tests/GauguinEngineTests/CombinationCounterTests.swift && git commit -m "feat(engine): port cage combination counter (operator mode)"
```

## Task 3: Port `ClassicalRating` + first parity test

- [ ] **Step 1: Write the failing parity test** at `ios/GauguinEngine/Tests/GauguinEngineTests/ClassicalRatingParityTests.swift`:

```swift
import XCTest
@testable import GauguinEngine

final class ClassicalRatingParityTests: XCTestCase {
    func testClassicalRatingMatchesOracle() throws {
        let fixtures = try Fixtures.all(in: Bundle.module)
        XCTAssertGreaterThanOrEqual(fixtures.count, 30, "run `./gradlew :fixtures:run` first")
        for (i, grid) in fixtures.enumerated() {
            let swiftRating = ClassicalRating.rating(for: grid)
            XCTAssertEqual(swiftRating, grid.classicalRating, accuracy: 1e-9,
                           "fixture #\(i) (\(grid.variant.digitSetting), \(grid.variant.width)x\(grid.variant.height))")
        }
    }
}
```

- [ ] **Step 2: Run it to verify it fails.**

Run: `cd ios/GauguinEngine && swift test --filter ClassicalRatingParityTests`
Expected: FAIL — `cannot find 'ClassicalRating' in scope`.

- [ ] **Step 3: Implement** `ios/GauguinEngine/Sources/GauguinEngine/ClassicalRating.swift`:

```swift
import Foundation

public enum ClassicalRating {
    /// ln(∏ cages |possibleCombinations|). Mirrors GridDifficultyCalculator.calculate().
    public static func rating(for grid: FixtureGrid) -> Double {
        guard let ds = DigitSetting(rawValue: grid.variant.digitSetting) else {
            fatalError("unknown digit setting \(grid.variant.digitSetting)")
        }
        let amount = max(grid.variant.width, grid.variant.height)
        let digits = ds.possibleDigits(amountOfNumbers: amount)
        let maxDigit = ds.maximumDigit(amountOfNumbers: amount)
        let byNumber = Dictionary(uniqueKeysWithValues: grid.cells.map { ($0.cellNumber, $0) })

        // ponytail: Double product instead of gauguin's BigInteger — within 1e-9 here, no overflow.
        var product = 1.0
        for cage in grid.cages {
            let positions = cage.cellNumbers.map { (row: byNumber[$0]!.row, column: byNumber[$0]!.column) }
            let c = CombinationCounter.count(action: cage.action, result: cage.result,
                                             cellPositions: positions, showOperators: grid.variant.showOperators,
                                             digits: digits, maximumDigit: maxDigit)
            product *= Double(c)
        }
        return Foundation.log(product) // natural log
    }
}
```

- [ ] **Step 4: Ensure fixtures exist, then run the parity test.**

Run: `./gradlew :fixtures:run && cd ios/GauguinEngine && swift test --filter ClassicalRatingParityTests`
Expected: PASS over the Plan-1 fixtures (FIRST_DIGIT_ONE, square, operator mode). If a fixture fails, print shows which variant/size — most likely a constraint or enumerator edge; compare that cage's Swift count to gauguin by adding a temporary dump in the exporter.

- [ ] **Step 5: Commit.**

```bash
git add ios/GauguinEngine/Sources/GauguinEngine/ClassicalRating.swift ios/GauguinEngine/Tests/GauguinEngineTests/ClassicalRatingParityTests.swift && git commit -m "feat(engine): classical rating matches oracle on base fixtures"
```

## Task 4: Extend the oracle to the full operator-mode matrix

- [ ] **Step 1: Replace the fixture loop in** `fixtures/src/main/kotlin/org/piepmeyer/gauguin/fixtures/FixtureExporter.kt`'s `main` **with the matrix** (keep the DTOs and `toFixture()`):

```kotlin
fun main() {
    val outDir = File("ios/GauguinEngine/Tests/GauguinEngineTests/Fixtures")
    outDir.mkdirs()
    val json = Json { prettyPrint = true }

    val sizes = listOf(GridSize(4, 4), GridSize(5, 5), GridSize(6, 6), GridSize(5, 6))
    var index = 0
    for (size in sizes) {
        for (ds in DigitSetting.entries) {
            for (op in GridCageOperation.entries) {
                for (usage in listOf(SingleCageUsage.FIXED_NUMBER, SingleCageUsage.DYNAMIC, SingleCageUsage.NO_SINGLE_CAGES)) {
                    val options = GameOptionsVariant.createClassic(ds)
                        .copy(cageOperation = op, singleCageUsage = usage, showOperators = true)
                    val variant = GameVariant(size, options)
                    val grid = GridCreator(variant).createRandomizedGridWithCages()
                    File(outDir, "op_${size.width}x${size.height}_${ds.name}_${op.name}_${usage.name}_$index.json")
                        .writeText(json.encodeToString(grid.toFixture()))
                    index++
                }
            }
        }
    }
    println("Wrote $index operator-mode fixtures to ${outDir.absolutePath}")
}
```

Add the imports `org.piepmeyer.gauguin.options.DigitSetting`, `GridCageOperation`, `SingleCageUsage` at the top.

- [ ] **Step 2: Regenerate fixtures and run the full parity suite.**

Run: `rm -f ios/GauguinEngine/Tests/GauguinEngineTests/Fixtures/*.json && ./gradlew :fixtures:run && cd ios/GauguinEngine && swift test --filter ClassicalRatingParityTests`
Expected: PASS across all digit settings (incl. primes/Fibonacci/Padovan/negatives), all operations, single-cage usages, and the rectangular 5×6. A failure localises to one `op_*_*` fixture name → inspect that cage's counts.

- [ ] **Step 3: Commit.**

```bash
git add fixtures ios/GauguinEngine/Tests/GauguinEngineTests/Fixtures && git commit -m "test(oracle): full operator-mode variant matrix; classical rating parity holds"
```

## Task 5: No-operator mode

- [ ] **Step 1: Add no-operator fixtures.** In `FixtureExporter.kt` `main`, after the operator loop, append a no-operator pass (operations are irrelevant when operators are hidden, so vary size + digit setting only):

```kotlin
    for (size in sizes) {
        for (ds in DigitSetting.entries) {
            val options = GameOptionsVariant.createClassic(ds)
                .copy(cageOperation = GridCageOperation.OPERATIONS_ALL, showOperators = false)
            val variant = GameVariant(size, options)
            val grid = GridCreator(variant).createRandomizedGridWithCages()
            File(outDir, "noop_${size.width}x${size.height}_${ds.name}_$index.json")
                .writeText(json.encodeToString(grid.toFixture()))
            index++
        }
    }
    println("Total $index fixtures.")
```

- [ ] **Step 2: Regenerate and run the full suite** (the no-operator counter is already implemented in Task 2; this proves it).

Run: `rm -f ios/GauguinEngine/Tests/GauguinEngineTests/Fixtures/*.json && ./gradlew :fixtures:run && cd ios/GauguinEngine && swift test`
Expected: all tests PASS, including `noop_*` fixtures. If a `noop_*` fixture fails, the divergence is in `noOperatorTwoCellCount` or the add∪mult content-union for ≥3 cells — compare that cage's count to gauguin.

- [ ] **Step 3: Commit.**

```bash
git add fixtures ios/GauguinEngine/Tests/GauguinEngineTests/Fixtures && git commit -m "feat(engine): no-operator classical rating parity"
```

## Plan 2 exit criteria

- `swift test` is green with the Swift `ClassicalRating` matching the oracle to 1e-9 across: all 7 digit settings, all 4 cage operations, all 3 single-cage usages, operator **and** no-operator mode, square and rectangular grids.
- `CombinationCounter` is a faithful, standalone port of gauguin's enumerators — reused by Plan 3 (generator validation) and available wherever combination counts are needed.

## Self-review

- **Spec coverage:** full variant parity (the grill's decision) is exercised — every digit setting incl. exotic, both operator modes, rectangular; the rating formula and all six cage actions (`none`, `singleAllPossibles`, `add`, `subtract`, `multiply`, `divide`) are covered.
- **Placeholder scan:** all code is complete and runnable; the one `fatalError` is a genuine guard for an unknown raw value, not a stub.
- **Type consistency:** `CombinationCounter.count(action:result:cellPositions:showOperators:digits:maximumDigit:)` is defined once and called identically in `CombinationCounterTests` and `ClassicalRating`; `DigitSetting.possibleDigits(amountOfNumbers:)`/`maximumDigit(amountOfNumbers:)` signatures match their uses; `FixtureGrid`/`Cell`/`Cage`/`CageAction` reused from Plan 1 unchanged.
- **Fidelity risk:** the generic positional constraint replaces per-type `satisfiesConstraints` predicates; Task 3–5 parity over the full matrix is the backstop. If a `TETRIS_*`/`FOUR_*`/exotic `L_*` shape ever diverges, port that type's predicate explicitly — but the shared-line rule matched every shape inspected.
```
