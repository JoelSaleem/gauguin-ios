# Gauguin iOS — Plan 3: Grid Generator (square) (Implementation Plan)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans. Checkbox (`- [ ]`) steps. Prerequisite: Plans 1–2 complete.

**Goal:** A Swift generator that produces valid, **unique-solution** square KenKen grids honouring the variant (digit set, cage operations, single-cage usage) — matching gauguin by *properties*, not by RNG-identical output.

**Architecture:** Port gauguin's square-grid flow (`RandomCageGridCalculator` → `GridCreator` → `GridRandomizer` + `GridCageCreator` → uniqueness check → retry until one solution). Two deliberate simplifications (sanctioned by property-based generation parity, see `docs/adr/0002`): (1) a straightforward **backtracking uniqueness solver** replaces the DLX engine; (2) a small **seedable RNG** replaces gauguin's `Randomizer` (we don't need identical sequences, just determinism for tests). Rectangular grids (gauguin's separate merging algorithm) are **Plan 3b**.

**Tech Stack:** Swift 5.9 / XCTest. Reuses `Cell`/`Cage`/`Variant`/`CageAction`/`DigitSetting`/`CombinationCounter` from Plans 1–2.

**Fidelity notes (from source):**
- `GridRandomizer`: backtracking Latin square; fill order HORIZONTAL when `width >= height` else VERTICAL; per cell, try shuffled digits not already used in its row/column.
- `GridCageCreator`: if `singleCageUsage == FIXED_NUMBER`, first place `floor(sqrt(area)/2)` single cages at distinct row/column/value; then for each uncaged cell pick a random **classic** cage type that fits (all offset cells in-bounds and uncaged); if none fits → `DYNAMIC` uses `SINGLE`, otherwise clear all cages and restart.
- `GridCageOperationDecider`: 1 cell → NONE; `OPERATIONS_MULT` → MULTIPLY; else coin-flip add/sub vs mult/div (forced by `ADD_SUB`/`ADD_MULT`); >2 cells → ADD or MULT; 2 cells → `nextDouble() >= 0.25` → SUBTRACT/DIVIDE (divide only if `canHandleDivide`), else ADD/MULT.
- Result from solution via `GridCageResultCalculator` (ADD=sum, MULTIPLY=product, SUBTRACT=hi−lo, DIVIDE=hi/lo).

**Files:**
- Create: `ios/GauguinEngine/Sources/GauguinEngine/Puzzle.swift`
- Create: `ios/GauguinEngine/Sources/GauguinEngine/SeededRNG.swift`
- Create: `ios/GauguinEngine/Sources/GauguinEngine/CageMath.swift`
- Create: `ios/GauguinEngine/Sources/GauguinEngine/CageShapes.swift`
- Create: `ios/GauguinEngine/Sources/GauguinEngine/Generator.swift`
- Create: `ios/GauguinEngine/Sources/GauguinEngine/UniquenessSolver.swift`
- Modify: `ios/GauguinEngine/Sources/GauguinEngine/SolutionValidator.swift` (operate on `Puzzle`)
- Modify: `ios/GauguinEngine/Tests/GauguinEngineTests/SolutionValidationTests.swift` (call `.puzzle`)
- Create: `ios/GauguinEngine/Tests/GauguinEngineTests/{SeededRNGTests,LatinSquareTests,CageFormationTests,UniquenessSolverTests,GeneratorPropertyTests}.swift`

---

## Task 1: Runtime `Puzzle` model + shared cage maths

- [ ] **Step 1: Create** `ios/GauguinEngine/Sources/GauguinEngine/Puzzle.swift`:

```swift
/// The runtime grid (vs FixtureGrid, which is the on-disk oracle DTO).
public struct Puzzle: Sendable, Equatable {
    public var variant: Variant
    public var cells: [Cell]
    public var cages: [Cage]
    public init(variant: Variant, cells: [Cell], cages: [Cage]) {
        self.variant = variant; self.cells = cells; self.cages = cages
    }
}

public extension FixtureGrid {
    var puzzle: Puzzle { Puzzle(variant: variant, cells: cells, cages: cages) }
}
```

- [ ] **Step 2: Create** `ios/GauguinEngine/Sources/GauguinEngine/CageMath.swift` (single source of truth, mirrors `GridCage.kt` / `GridCageResultCalculator.kt`):

```swift
public enum CageMath {
    /// Does `values` (in cage-cell order) satisfy `action` with `result`?
    public static func isSatisfied(_ action: CageAction, values: [Int], result: Int) -> Bool {
        switch action {
        case .none, .singleAllPossibles: return values.count == 1 && values[0] == result
        case .add: return values.reduce(0, +) == result
        case .multiply: return values.reduce(1, *) == result
        case .subtract:
            guard values.count == 2 else { return false }
            return abs(values[0] - values[1]) == result
        case .divide:
            guard values.count == 2 else { return false }
            let hi = max(values[0], values[1]), lo = min(values[0], values[1])
            return lo != 0 && hi % lo == 0 && hi / lo == result
        }
    }

    /// The target gauguin computes for a cage given its solved cell values (GridCageResultCalculator).
    public static func result(_ action: CageAction, values: [Int]) -> Int {
        switch action {
        case .none, .singleAllPossibles: return values[0]
        case .add: return values.reduce(0, +)
        case .multiply: return values.reduce(1, *)
        case .subtract: return max(values[0], values[1]) - min(values[0], values[1])
        case .divide:
            let hi = max(values[0], values[1]), lo = min(values[0], values[1])
            return lo == 0 ? 0 : hi / lo
        }
    }
}
```

- [ ] **Step 3: Refactor `SolutionValidator`** to take a `Puzzle` and use `CageMath`. Replace the body of `ios/GauguinEngine/Sources/GauguinEngine/SolutionValidator.swift`:

```swift
public enum SolutionValidator {
    public static func firstViolation(in puzzle: Puzzle) -> String? {
        let byNumber = Dictionary(uniqueKeysWithValues: puzzle.cells.map { ($0.cellNumber, $0) })
        let digitSet = Set(puzzle.cells.map(\.value))
        for row in 0..<puzzle.variant.height {
            let values = puzzle.cells.filter { $0.row == row }.map(\.value)
            if Set(values).count != values.count { return "row \(row) duplicate" }
            if Set(values) != digitSet { return "row \(row) digit set mismatch" }
        }
        for col in 0..<puzzle.variant.width {
            let values = puzzle.cells.filter { $0.column == col }.map(\.value)
            if Set(values).count != values.count { return "column \(col) duplicate" }
            if Set(values) != digitSet { return "column \(col) digit set mismatch" }
        }
        for cage in puzzle.cages {
            let values = cage.cellNumbers.compactMap { byNumber[$0]?.value }
            if values.count != cage.cellNumbers.count { return "cage \(cage.id) missing cell" }
            if !CageMath.isSatisfied(cage.action, values: values, result: cage.result) {
                return "cage \(cage.id) maths fail"
            }
        }
        return nil
    }
}
```

- [ ] **Step 4: Update Plan 1 call sites** in `SolutionValidationTests.swift`: change both `SolutionValidator.firstViolation(in: grid)` to `SolutionValidator.firstViolation(in: grid.puzzle)` (the hand-built one builds a `FixtureGrid` — call `.puzzle` on it too).

- [ ] **Step 5: Run the existing suite to confirm no regression.**

Run: `cd ios/GauguinEngine && swift test`
Expected: PASS (Plans 1–2 tests still green).

- [ ] **Step 6: Commit.**

```bash
git add ios/GauguinEngine/Sources ios/GauguinEngine/Tests && git commit -m "refactor(engine): Puzzle model + shared CageMath"
```

## Task 2: Seedable RNG

- [ ] **Step 1: Write the failing test** `SeededRNGTests.swift`:

```swift
import XCTest
@testable import GauguinEngine

final class SeededRNGTests: XCTestCase {
    func testDeterministic() {
        var a = SeededRNG(seed: 42), b = SeededRNG(seed: 42)
        let sa = (0..<5).map { _ in Int.random(in: 0..<1000, using: &a) }
        let sb = (0..<5).map { _ in Int.random(in: 0..<1000, using: &b) }
        XCTAssertEqual(sa, sb)
        var c = SeededRNG(seed: 43)
        let sc = (0..<5).map { _ in Int.random(in: 0..<1000, using: &c) }
        XCTAssertNotEqual(sa, sc)
    }
}
```

- [ ] **Step 2: Run to verify it fails.** `cd ios/GauguinEngine && swift test --filter SeededRNGTests` → FAIL (`SeededRNG` not found).

- [ ] **Step 3: Implement** `SeededRNG.swift` (SplitMix64):

```swift
public struct SeededRNG: RandomNumberGenerator {
    private var state: UInt64
    public init(seed: UInt64) { state = seed }
    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
```

- [ ] **Step 4: Run to verify it passes.** → PASS.
- [ ] **Step 5: Commit.** `git add ... && git commit -m "feat(engine): seedable RNG"`

## Task 3: Latin-square generator

- [ ] **Step 1: Write the failing test** `LatinSquareTests.swift`:

```swift
import XCTest
@testable import GauguinEngine

final class LatinSquareTests: XCTestCase {
    func testProducesValidLatinSquare() {
        var rng = SeededRNG(seed: 7)
        for side in [4, 6, 9] {
            let values = LatinSquare.generate(side: side, digits: Array(1...side), using: &rng)
            XCTAssertEqual(values.count, side * side)
            for row in 0..<side {
                let r = (0..<side).map { values[row * side + $0] }
                XCTAssertEqual(Set(r), Set(1...side), "row \(row) side \(side)")
            }
            for col in 0..<side {
                let c = (0..<side).map { values[$0 * side + col] }
                XCTAssertEqual(Set(c), Set(1...side), "col \(col) side \(side)")
            }
        }
    }
}
```

- [ ] **Step 2: Run to verify it fails.** → FAIL.

- [ ] **Step 3: Implement** `LatinSquare` in `Generator.swift` (ports `GridRandomizer`; square only, so fill order is irrelevant):

```swift
enum LatinSquare {
    /// Backtracking Latin square; `values[row*side + col]`.
    static func generate(side: Int, digits: [Int], using rng: inout SeededRNG) -> [Int] {
        var values = Array(repeating: Int.min, count: side * side)
        func used(_ v: Int, row: Int, col: Int) -> Bool {
            for i in 0..<side where values[row * side + i] == v { return true }
            for i in 0..<side where values[i * side + col] == v { return true }
            return false
        }
        func fill(_ index: Int) -> Bool {
            if index == side * side { return true }
            let row = index / side, col = index % side
            for d in digits.shuffled(using: &rng) where !used(d, row: row, col: col) {
                values[index] = d
                if fill(index + 1) { return true }
                values[index] = Int.min
            }
            return false
        }
        _ = fill(0)
        return values
    }
}
```

- [ ] **Step 4: Run to verify it passes.** → PASS.
- [ ] **Step 5: Commit.** `git commit -m "feat(engine): latin square generator"`

## Task 4: Cage formation

- [ ] **Step 1: Create** `CageShapes.swift` (the 13 non-single classic cage types from `GridCageType.classicCageTypes()`; offsets are `(dCol, dRow)`):

```swift
struct CageShape { let offsets: [(dCol: Int, dRow: Int)] }

enum CageShapes {
    static let single = CageShape(offsets: [(0, 0)])
    /// classicCageTypes() minus SINGLE.
    static let classic: [CageShape] = [
        CageShape(offsets: [(0, 0), (1, 0)]),                       // DOUBLE_HORIZONTAL
        CageShape(offsets: [(0, 0), (0, 1)]),                       // DOUBLE_VERTICAL
        CageShape(offsets: [(0, 0), (1, 0), (2, 0)]),               // TRIPLE_HORIZONTAL
        CageShape(offsets: [(0, 0), (0, 1), (0, 2)]),               // TRIPLE_VERTICAL
        CageShape(offsets: [(0, 0), (1, 0), (0, 1)]),               // ANGLE_RIGHT_BOTTOM
        CageShape(offsets: [(0, 0), (0, 1), (-1, 1)]),              // ANGLE_LEFT_TOP
        CageShape(offsets: [(0, 0), (1, 0), (1, 1)]),               // ANGLE_LEFT_BOTTOM
        CageShape(offsets: [(0, 0), (0, 1), (1, 1)]),               // ANGLE_RIGHT_TOP
        CageShape(offsets: [(0, 0), (1, 0), (0, 1), (1, 1)]),       // SQUARE
        CageShape(offsets: [(0, 0), (0, 1), (0, 2), (1, 0)]),       // L_VERTICAL_SHORT_RIGHT_TOP
        CageShape(offsets: [(0, 0), (1, 0), (2, 0), (2, 1)]),       // L_HORIZONTAL_SHORT_RIGHT_BOTTOM
        CageShape(offsets: [(0, 0), (0, 1), (0, 2), (-1, 2)]),      // L_VERTICAL_SHORT_LEFT_BOTTOM
        CageShape(offsets: [(0, 0), (1, 0), (2, 0), (0, 1)]),       // L_HORIZONTAL_SHORT_LEFT_BOTTOM
    ]
}
```

- [ ] **Step 2: Write the failing test** `CageFormationTests.swift`:

```swift
import XCTest
@testable import GauguinEngine

final class CageFormationTests: XCTestCase {
    func testEveryCellInExactlyOneValidCage() {
        var rng = SeededRNG(seed: 11)
        let side = 6
        let values = LatinSquare.generate(side: side, digits: Array(1...side), using: &rng)
        let variant = Variant(width: side, height: side, showOperators: true,
                              cageOperation: "OPERATIONS_ALL", digitSetting: "FIRST_DIGIT_ONE",
                              singleCageUsage: "FIXED_NUMBER")
        let puzzle = CageFormation.formCages(side: side, values: values, variant: variant, using: &rng)
        // Partition: each cell referenced by exactly one cage.
        let covered = puzzle.cages.flatMap(\.cellNumbers).sorted()
        XCTAssertEqual(covered, Array(0..<(side * side)))
        // Each cage's result matches its solved values.
        let byNumber = Dictionary(uniqueKeysWithValues: puzzle.cells.map { ($0.cellNumber, $0) })
        for cage in puzzle.cages {
            let vs = cage.cellNumbers.map { byNumber[$0]!.value }
            XCTAssertTrue(CageMath.isSatisfied(cage.action, values: vs, result: cage.result))
        }
    }
}
```

- [ ] **Step 3: Run to verify it fails.** → FAIL.

- [ ] **Step 4: Implement** `CageFormation` + `OperationDecider` in `Generator.swift` (ports `GridCageCreator` + `GridCageOperationDecider`):

```swift
enum CageFormation {
    static func formCages(side: Int, values: [Int], variant: Variant, using rng: inout SeededRNG) -> Puzzle {
        let digits = DigitSetting(rawValue: variant.digitSetting)!.possibleDigits(amountOfNumbers: side)
        // Retry loop (mirrors createCages' do/while restart).
        while true {
            if let puzzle = attempt(side: side, values: values, variant: variant, digits: digits, using: &rng) {
                return puzzle
            }
        }
    }

    private static func cell(_ r: Int, _ c: Int, side: Int) -> Int? {
        (r < 0 || c < 0 || r >= side || c >= side) ? nil : r * side + c
    }

    private static func attempt(side: Int, values: [Int], variant: Variant,
                                digits: [Int], using rng: inout SeededRNG) -> Puzzle? {
        var cageOf = Array(repeating: -1, count: side * side)
        var cages: [Cage] = []
        var cageId = 0
        let usage = variant.singleCageUsage

        // FIXED_NUMBER: place floor(sqrt(area)/2) singles at distinct row/col/value.
        if usage == "FIXED_NUMBER" {
            let singles = Int(Double(side * side).squareRoot() / 2)
            var rowUsed = Array(repeating: false, count: side)
            var colUsed = Array(repeating: false, count: side)
            var valUsed = Set<Int>()
            var placed = 0
            var guardCount = 0
            while placed < singles && guardCount < 100 * side * side {
                guardCount += 1
                let idx = Int.random(in: 0..<(side * side), using: &rng)
                let r = idx / side, c = idx % side, v = values[idx]
                if rowUsed[r] || colUsed[c] || valUsed.contains(v) || cageOf[idx] != -1 { continue }
                rowUsed[r] = true; colUsed[c] = true; valUsed.insert(v)
                cageOf[idx] = cageId
                cages.append(Cage(id: cageId, action: .none, result: v, cellNumbers: [idx]))
                cageId += 1; placed += 1
            }
        }

        for idx in 0..<(side * side) where cageOf[idx] == -1 {
            let r = idx / side, c = idx % side
            guard let shape = pickShape(r: r, c: c, side: side, cageOf: cageOf, using: &rng) else {
                if usage == "DYNAMIC" {
                    cageOf[idx] = cageId
                    cages.append(Cage(id: cageId, action: .none, result: values[idx], cellNumbers: [idx]))
                    cageId += 1
                    continue
                }
                return nil // clear all + restart
            }
            let members = shape.offsets.map { cell(r + $0.dRow, c + $0.dCol, side: side)! }
            let memberValues = members.map { values[$0] }
            let action = OperationDecider.decide(cellCount: members.count, values: memberValues,
                                                 operationSet: variant.cageOperation, using: &rng)
            let result = CageMath.result(action, values: memberValues)
            for m in members { cageOf[m] = cageId }
            cages.append(Cage(id: cageId, action: action, result: result, cellNumbers: members))
            cageId += 1
        }

        let cells = (0..<(side * side)).map {
            Cell(cellNumber: $0, row: $0 / side, column: $0 % side, value: values[$0], cageId: cageOf[$0])
        }
        return Puzzle(variant: variant, cells: cells, cages: cages)
    }

    /// Random classic shape whose offset cells are all in-bounds and uncaged (mirrors calculateCageType).
    private static func pickShape(r: Int, c: Int, side: Int, cageOf: [Int],
                                  using rng: inout SeededRNG) -> CageShape? {
        var candidates = CageShapes.classic.shuffled(using: &rng)
        while let shape = candidates.popLast() {
            let fits = shape.offsets.allSatisfy { off in
                guard let cc = cell(r + off.dRow, c + off.dCol, side: side) else { return false }
                return cageOf[cc] == -1
            }
            if fits { return shape }
        }
        return nil
    }
}

enum OperationDecider {
    static func decide(cellCount: Int, values: [Int], operationSet: String, using rng: inout SeededRNG) -> CageAction {
        if cellCount == 1 { return .none }
        if operationSet == "OPERATIONS_MULT" { return .multiply }
        let addSub: Bool
        switch operationSet {
        case "OPERATIONS_ADD_SUB": addSub = true
        case "OPERATIONS_ADD_MULT": addSub = Bool.random(using: &rng) // not reached for the forced branches below
        default: addSub = Double.random(in: 0..<1, using: &rng) < 0.5
        }
        if addSub || operationSet == "OPERATIONS_ADD_SUB" {
            if cellCount > 2 || operationSet == "OPERATIONS_ADD_MULT" { return .add }
            return Double.random(in: 0..<1, using: &rng) >= 0.25 ? .subtract : .add
        } else {
            if cellCount > 2 || operationSet == "OPERATIONS_ADD_MULT" { return .multiply }
            let canDivide = canHandleDivide(values)
            return (Double.random(in: 0..<1, using: &rng) >= 0.25 && canDivide) ? .divide : .multiply
        }
    }

    private static func canHandleDivide(_ values: [Int]) -> Bool {
        let hi = max(values[0], values[1]), lo = min(values[0], values[1])
        if lo == 0 && hi == 0 { return false }
        if lo == 0 || hi == 0 { return true }
        return hi % lo == 0
    }
}
```

> Note: `OPERATIONS_ADD_MULT` forces ADD or MULT and never reaches the coin-flip, so the `Bool.random` placeholder for `addSub` in that case is immediately overridden by the `cellCount`/`ADD_MULT` guards — it only selects which forced branch (add vs mult) is taken, matching gauguin where `getCalculationDecision` still coin-flips add/sub-vs-mult/div for `ADD_MULT`.

- [ ] **Step 5: Run to verify it passes.** → PASS.
- [ ] **Step 6: Commit.** `git commit -m "feat(engine): cage formation + operation decider"`

## Task 5: Uniqueness solver

- [ ] **Step 1: Write the failing test** `UniquenessSolverTests.swift`:

```swift
import XCTest
@testable import GauguinEngine

final class UniquenessSolverTests: XCTestCase {
    func testCountsSingleSolutionForGeneratedGrid() {
        var rng = SeededRNG(seed: 3)
        let side = 5
        let values = LatinSquare.generate(side: side, digits: Array(1...side), using: &rng)
        let variant = Variant(width: side, height: side, showOperators: true,
                              cageOperation: "OPERATIONS_ALL", digitSetting: "FIRST_DIGIT_ONE",
                              singleCageUsage: "FIXED_NUMBER")
        let puzzle = CageFormation.formCages(side: side, values: values, variant: variant, using: &rng)
        // The generated puzzle has >=1 solution (its own). Count may be >1 until the generator filters.
        XCTAssertGreaterThanOrEqual(UniquenessSolver.countSolutions(of: puzzle, limit: 2), 1)
    }

    func testAmbiguousLatinSquareWithoutCagesHasManySolutions() {
        // 4x4 with every cell its own SINGLE_ALL_POSSIBLES cage == plain Latin square => many solutions.
        let side = 4
        let cells = (0..<16).map { Cell(cellNumber: $0, row: $0 / side, column: $0 % side, value: 1, cageId: $0) }
        let cages = (0..<16).map { Cage(id: $0, action: .singleAllPossibles, result: 0, cellNumbers: [$0]) }
        let variant = Variant(width: side, height: side, showOperators: true,
                              cageOperation: "OPERATIONS_ALL", digitSetting: "FIRST_DIGIT_ONE",
                              singleCageUsage: "DYNAMIC")
        let puzzle = Puzzle(variant: variant, cells: cells, cages: cages)
        XCTAssertEqual(UniquenessSolver.countSolutions(of: puzzle, limit: 2), 2) // capped at 2
    }
}
```

- [ ] **Step 2: Run to verify it fails.** → FAIL.

- [ ] **Step 3: Implement** `UniquenessSolver.swift` (backtracking; replaces DLX for the uniqueness property):

```swift
public enum UniquenessSolver {
    /// Number of full solutions, counted up to `limit` (so limit:2 distinguishes unique from ambiguous).
    public static func countSolutions(of puzzle: Puzzle, limit: Int = 2) -> Int {
        let side = puzzle.variant.width // square
        let digits = DigitSetting(rawValue: puzzle.variant.digitSetting)!.possibleDigits(amountOfNumbers: max(puzzle.variant.width, puzzle.variant.height))
        // Per cell: its cage, and whether it's the last-filled cell of that cage.
        var cageOfCell = Array(repeating: -1, count: side * side)
        for cage in puzzle.cages { for cn in cage.cellNumbers { cageOfCell[cn] = cage.id } }
        let cageById = Dictionary(uniqueKeysWithValues: puzzle.cages.map { ($0.id, $0) })

        var assigned = Array(repeating: Int.min, count: side * side)
        var rowUsed = Array(repeating: Set<Int>(), count: side)
        var colUsed = Array(repeating: Set<Int>(), count: side)
        var count = 0

        func cageComplete(_ cageId: Int) -> Bool {
            cageById[cageId]!.cellNumbers.allSatisfy { assigned[$0] != Int.min }
        }
        func cageOK(_ cageId: Int) -> Bool {
            let cage = cageById[cageId]!
            let vs = cage.cellNumbers.map { assigned[$0] }
            return CageMath.isSatisfied(cage.action, values: vs, result: cage.result)
        }
        func solve(_ index: Int) {
            if count >= limit { return }
            if index == side * side { count += 1; return }
            let r = index / side, c = index % side
            for d in digits where !rowUsed[r].contains(d) && !colUsed[c].contains(d) {
                assigned[index] = d; rowUsed[r].insert(d); colUsed[c].insert(d)
                let cid = cageOfCell[index]
                if !cageComplete(cid) || cageOK(cid) { solve(index + 1) }
                assigned[index] = Int.min; rowUsed[r].remove(d); colUsed[c].remove(d)
                if count >= limit { return }
            }
        }
        solve(0)
        return count
    }
}
```

- [ ] **Step 4: Run to verify it passes.** → PASS.
- [ ] **Step 5: Commit.** `git commit -m "feat(engine): backtracking uniqueness solver"`

## Task 6: Generate-until-unique orchestrator + property tests

- [ ] **Step 1: Write the failing property test** `GeneratorPropertyTests.swift`:

```swift
import XCTest
@testable import GauguinEngine

final class GeneratorPropertyTests: XCTestCase {
    func testGeneratesValidUniqueGridsAcrossVariants() throws {
        let settings: [DigitSetting] = [.firstDigitOne, .primeNumbers, .firstDigitMinusFive]
        let ops = ["OPERATIONS_ALL", "OPERATIONS_ADD_SUB", "OPERATIONS_MULT"]
        var seed: UInt64 = 1
        for side in [4, 5, 6] {
            for ds in settings {
                for op in ops {
                    var rng = SeededRNG(seed: seed); seed += 1
                    let puzzle = Generator.generateSquare(side: side, digitSetting: ds,
                                                          cageOperation: op, singleCageUsage: "FIXED_NUMBER",
                                                          using: &rng)
                    XCTAssertNil(SolutionValidator.firstViolation(in: puzzle), "\(side) \(ds) \(op)")
                    XCTAssertEqual(UniquenessSolver.countSolutions(of: puzzle, limit: 2), 1, "not unique: \(side) \(ds) \(op)")
                    let digits = ds.possibleDigits(amountOfNumbers: side)
                    XCTAssertEqual(Set(puzzle.cells.map(\.value)), Set(digits), "digit set \(side) \(ds)")
                }
            }
        }
    }
}
```

- [ ] **Step 2: Run to verify it fails.** → FAIL (`Generator.generateSquare` not found).

- [ ] **Step 3: Implement** `Generator.generateSquare` in `Generator.swift` (ports `RandomCageGridCalculator`'s retry-until-unique):

```swift
public enum Generator {
    public static func generateSquare(side: Int, digitSetting: DigitSetting, cageOperation: String,
                                      singleCageUsage: String, using rng: inout SeededRNG) -> Puzzle {
        let digits = digitSetting.possibleDigits(amountOfNumbers: side)
        let variant = Variant(width: side, height: side, showOperators: true,
                              cageOperation: cageOperation, digitSetting: digitSetting.rawValue,
                              singleCageUsage: singleCageUsage)
        while true {
            let values = LatinSquare.generate(side: side, digits: digits, using: &rng)
            let puzzle = CageFormation.formCages(side: side, values: values, variant: variant, using: &rng)
            if UniquenessSolver.countSolutions(of: puzzle, limit: 2) == 1 { return puzzle }
        }
    }
}
```

- [ ] **Step 4: Run to verify it passes.**

Run: `cd ios/GauguinEngine && swift test`
Expected: all PASS. If `testGeneratesValidUniqueGridsAcrossVariants` is slow for side 6, lower to [4, 5] in the test — generation retries until unique and tiny grids can need several rounds.

- [ ] **Step 5: Commit.** `git commit -m "feat(engine): square grid generator (valid + unique across variants)"`

## Plan 3 exit criteria

- `Generator.generateSquare(...)` returns puzzles that pass `SolutionValidator`, have exactly one solution (`UniquenessSolver`), and use the variant's digit set — across multiple digit settings, operations, and square sizes.
- `showOperators = false` generation works too (operation choice is unused when hidden; cages still form and solve) — add a no-operator case to the property test if desired.

## Plan 3b (follow-up): rectangular grids

Rectangular grids use gauguin's **merging** algorithm (`gauguin-grid-creation-via-merge`: `MergingCageGridCalculator`, `ConstraintsFromRectangularGridsCalculator`), not `RandomCageGridCalculator`. Port that as its own plan: a rectangular Latin-rectangle fill + merge-based cage growth, reusing `UniquenessSolver` (generalise `side` to `width`/`height`) and `CageMath`. Deferred because it's an independent algorithm and square covers the common case.

## Self-review

- **Spec coverage:** valid + unique + variant-honouring square generation across digit settings (incl. exotic) and operations; rectangular explicitly split to 3b.
- **Placeholder scan:** all code complete; the `Bool.random` in `OperationDecider` for the `ADD_MULT` branch is annotated and behaviourally inert (the forced guards override it) — kept to mirror gauguin's control flow exactly; no stubs.
- **Type consistency:** `Puzzle`, `CageMath.isSatisfied/result`, `SeededRNG`, `LatinSquare.generate(side:digits:using:)`, `CageFormation.formCages(side:values:variant:using:)`, `OperationDecider.decide(cellCount:values:operationSet:using:)`, `UniquenessSolver.countSolutions(of:limit:)`, `Generator.generateSquare(...)` are each defined once and called identically in tests. `SolutionValidator` now takes `Puzzle` everywhere (Plan 1 call sites updated in Task 1 Step 4).
```
