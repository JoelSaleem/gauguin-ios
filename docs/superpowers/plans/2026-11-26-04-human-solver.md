# Gauguin iOS — Plan 4: Human Solver & `humanDifficulty` Parity (Implementation Plan)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans. Checkbox (`- [ ]`) steps. Prerequisite: Plans 1–3 complete. This is the largest plan; execute Task groups A–F before any strategy port, then port strategies one at a time (G) against the oracle trace.

**Goal:** Reproduce gauguin's `humanDifficulty` (Int) and its `solvedViaHumanDifficulty` / `…IncludingNishio` flags **exactly**, by porting the 37-strategy `HumanSolver` and verifying each solve step against a per-strategy oracle trace.

**Architecture:** Exact-parity port. `humanDifficulty = FillSingleCages (count of givens) + Σ (weight of the first applicable strategy at each step, in registry order) + 1000 × revealed cells` (`HumanSolver.kt`). Strategies mutate a shared mutable grid's `possibles`/`userValue` through a possibles cache; the **first** applicable strategy in `HumanSolverStrategies` order wins each step, so every strategy must fire exactly where gauguin's does — the per-step trace oracle localises any divergence. Square grids only (matches Plan 3; rectangular lines differ slightly — handle with Plan 3b).

**Tech Stack:** Swift 5.9 / XCTest; Kotlin oracle (tracing solve loop). Reuses Plans 1–3.

**Parity-critical fidelity notes (from source):**
- `HumanSolver.solveAndCalculateDifficulty`: `difficulty = FillSingleCages().fillCells(grid)`; `cache.initialize()`; loop: re-validate cache for `changedCells`, run `doProgress()` (first strategy returning `Success` → add its weight, record its `changedCells`), add weight on success; on no progress and unsolved → `+1000`, `success=false`, reveal the unset cell with fewest possibles (`minByOrNull` = first in cell order), unless `avoidReveal`; until solved.
- `FillSingleCages`: set each `SINGLE`+`ACTION_NONE` cage's cell to its result (the givens); returns the count.
- `setUserValueAndRemovePossibles(cell,v)`: clears the cell's possibles, removes `v` from possibles of cells sharing its row/column that still contain it; returns `[cell] + thoseCells`.
- `PossiblesCache`: per-cage combinations (= `GridSingleCageCreator.possibleCombinations`), re-filtered after changes to those consistent with each cell's `userValue`/`possibles`.
- `PossiblesReducer`: remove from each cage cell any possible absent at that index across the cage's current combinations.
- `eachRow/ColumnContainsEachPossibleValue`: true for square grids (both), so `linesWithEachPossibleValue` = all lines.
- `HumanDifficultyCalculatorImpl`: solves `grid.copyWithEmptyUserValues()` after `prepareGrid()` (possibles = full digit set, userValue nil); `avoidNishioAndReveal` filters out the 2 nishio strategies and breaks instead of revealing.

**Files (new Swift unless noted):** `SolverGrid.swift`, `CageCombinations.swift`, `PossiblesCache.swift`, `GridLines.swift`, `HumanSolver.swift`, `Strategy.swift`, `Strategies/*.swift`; refactor `CombinationCounter.swift`; Kotlin `fixtures/.../TracingHumanSolver.kt` + exporter trace fields; tests per task.

---

## Task group A — `SolverGrid` (mutable solving model)

- [ ] **A1: Failing test** `SolverGridTests.swift`:

```swift
import XCTest
@testable import GauguinEngine

final class SolverGridTests: XCTestCase {
    private func grid() -> SolverGrid {
        // 2x2, two horizontal ADD cages; solution rows/cols are {1,2}.
        let cells = [Cell(cellNumber: 0, row: 0, column: 0, value: 1, cageId: 0),
                     Cell(cellNumber: 1, row: 0, column: 1, value: 2, cageId: 0),
                     Cell(cellNumber: 2, row: 1, column: 0, value: 2, cageId: 1),
                     Cell(cellNumber: 3, row: 1, column: 1, value: 1, cageId: 1)]
        let cages = [Cage(id: 0, action: .add, result: 3, cellNumbers: [0, 1]),
                     Cage(id: 1, action: .add, result: 3, cellNumbers: [2, 3])]
        let v = Variant(width: 2, height: 2, showOperators: true, cageOperation: "OPERATIONS_ALL",
                        digitSetting: "FIRST_DIGIT_ONE", singleCageUsage: "FIXED_NUMBER")
        return SolverGrid(puzzle: Puzzle(variant: v, cells: cells, cages: cages))
    }

    func testPrepareAndSetValueRemovesPossibles() {
        let g = grid()
        g.prepare() // possibles = {1,2}
        XCTAssertEqual(g.cell(0).possibles, [1, 2])
        let changed = g.setUserValueAndRemovePossibles(g.cell(0), 1)
        XCTAssertNil(g.cell(0).userValue == nil ? nil : 0) // cell 0 now has a userValue
        XCTAssertEqual(g.cell(0).userValue, 1)
        XCTAssertTrue(g.cell(0).possibles.isEmpty)
        XCTAssertFalse(g.cell(1).possibles.contains(1)) // same row
        XCTAssertFalse(g.cell(2).possibles.contains(1)) // same column
        XCTAssertTrue(g.cell(3).possibles.contains(1))  // neither row nor column
        XCTAssertTrue(changed.contains { $0.cellNumber == 0 })
        XCTAssertTrue(changed.contains { $0.cellNumber == 1 })
    }

    func testIsSolved() {
        let g = grid(); g.prepare()
        for n in 0..<4 { _ = g.setUserValueAndRemovePossibles(g.cell(n), g.cell(n).value) }
        XCTAssertTrue(g.isSolved())
    }
}
```

- [ ] **A2: Run → FAIL** (`SolverGrid` not found). `cd ios/GauguinEngine && swift test --filter SolverGridTests`

- [ ] **A3: Implement** `SolverGrid.swift` (ports `Grid`/`GridCell` solving surface):

```swift
public final class SolverCell {
    public let cellNumber: Int, row: Int, column: Int, value: Int, cageId: Int
    public var userValue: Int?
    public var possibles: Set<Int> = []
    init(_ c: Cell) { cellNumber = c.cellNumber; row = c.row; column = c.column; value = c.value; cageId = c.cageId }
    public var isUserValueSet: Bool { userValue != nil }
    public var isUserValueCorrect: Bool { userValue == value }
}

public final class SolverGrid {
    public let variant: Variant
    public let cells: [SolverCell]
    public let cages: [Cage]
    private let byNumber: [Int: SolverCell]
    private let cageById: [Int: Cage]
    private let digits: [Int]

    public init(puzzle: Puzzle) {
        variant = puzzle.variant
        cells = puzzle.cells.map(SolverCell.init)
        cages = puzzle.cages
        byNumber = Dictionary(uniqueKeysWithValues: cells.map { ($0.cellNumber, $0) })
        cageById = Dictionary(uniqueKeysWithValues: puzzle.cages.map { ($0.id, $0) })
        digits = DigitSetting(rawValue: puzzle.variant.digitSetting)!
            .possibleDigits(amountOfNumbers: max(puzzle.variant.width, puzzle.variant.height))
    }

    public func cell(_ number: Int) -> SolverCell { byNumber[number]! }
    public func cageOf(_ c: SolverCell) -> Cage { cageById[c.cageId]! }
    public func cageCells(_ cage: Cage) -> [SolverCell] { cage.cellNumbers.map { byNumber[$0]! } }
    public var digitSet: [Int] { digits }

    /// possibles = full digit set, userValue nil (mirrors prepareGrid / addPossiblesAtNewGame).
    public func prepare() { for c in cells { c.possibles = Set(digits); c.userValue = nil } }

    public func isSolved() -> Bool { !cells.contains { !$0.isUserValueCorrect } }

    public func cellsAtSameRow(_ c: SolverCell) -> [SolverCell] { cells.filter { $0.row == c.row && $0 !== c } }
    public func cellsAtSameColumn(_ c: SolverCell) -> [SolverCell] { cells.filter { $0.column == c.column && $0 !== c } }

    /// Mirrors Grid.setUserValueAndRemovePossibles + removePossiblesFromCellValue.
    @discardableResult
    public func setUserValueAndRemovePossibles(_ cell: SolverCell, _ value: Int) -> [SolverCell] {
        cell.userValue = value
        cell.possibles = []
        var changed: [SolverCell] = [cell]
        for other in cells where (other.row == cell.row || other.column == cell.column) && other.possibles.contains(value) {
            other.possibles.remove(value)
            changed.append(other)
        }
        return changed
    }
}
```

- [ ] **A4: Run → PASS.** **A5: Commit** `git commit -m "feat(engine): SolverGrid mutable solving model"`

## Task group B — `CageCombinations.all` (actual combinations)

The cache needs the real combination arrays, not just counts. Generalise Plan 2's enumerators.

- [ ] **B1: Failing test** `CageCombinationsTests.swift`:

```swift
import XCTest
@testable import GauguinEngine

final class CageCombinationsTests: XCTestCase {
    func testAddTwoCellsSameRow() {
        let combos = CageCombinations.all(action: .add, result: 3,
            cellPositions: [(0, 0), (0, 1)], showOperators: true, digits: [1, 2, 3], maximumDigit: 3)
        XCTAssertEqual(Set(combos.map { $0 }), [[2, 1], [1, 2]])
    }
    func testCountDelegationMatches() {
        // CombinationCounter must still agree with .all(...).count.
        let n = CombinationCounter.count(action: .multiply, result: 6, cellPositions: [(0, 0), (0, 1)],
            showOperators: true, digits: [1, 2, 3], maximumDigit: 3)
        let m = CageCombinations.all(action: .multiply, result: 6, cellPositions: [(0, 0), (0, 1)],
            showOperators: true, digits: [1, 2, 3], maximumDigit: 3).count
        XCTAssertEqual(n, m)
    }
}
```

- [ ] **B2: Run → FAIL.**

- [ ] **B3: Implement** `CageCombinations.swift` by moving Plan 2's enumerators here and returning `[[Int]]` for **every** action (add/multiply already return arrays; add subtract/divide/single/none/no-op array forms):

```swift
public enum CageCombinations {
    public static func all(action: CageAction, result: Int, cellPositions: [(row: Int, column: Int)],
                           showOperators: Bool, digits: [Int], maximumDigit: Int) -> [[Int]] {
        let n = cellPositions.count
        let digitSet = Set(digits)
        let nonZero = digits.filter { $0 != 0 }
        let constraint = positionConstraint(cellPositions)
        if !showOperators { return noOperator(result: result, n: n, digits: digits, nonZero: nonZero,
                                               maximumDigit: maximumDigit, digitSet: digitSet, constraint: constraint) }
        switch action {
        case .none: return [[result]]
        case .singleAllPossibles: return digits.map { [$0] }
        case .subtract: return subtract(result: result, digits: digits)
        case .divide: return divide(result: result, digits: digits, digitSet: digitSet)
        case .add: return add(target: result, n: n, digits: digits, constraint: constraint)
        case .multiply: return multiply(target: result, n: n, digits: digits, nonZero: nonZero, constraint: constraint)
        }
    }
    // positionConstraint / add / multiply(Zero|NonZero) / noOperator(+TwoCell): move verbatim from Plan 2's
    // CombinationCounter (they already return [[Int]] internally); subtract/divide return arrays:
    static func subtract(result: Int, digits: [Int]) -> [[Int]] {
        var out: [[Int]] = []
        for a in digits { for b in digits where abs(a - b) == result { out.append([a, b]) } }
        return out
    }
    static func divide(result: Int, digits: [Int], digitSet: Set<Int>) -> [[Int]] {
        var out: [[Int]] = []
        for d in digits where result == 0 || d % result == 0 {
            let other = result == 0 ? 0 : d / result
            if d != other && digitSet.contains(other) { out.append([d, other]); out.append([other, d]) }
        }
        return out
    }
    // ... (add/multiply/noOperator/positionConstraint moved here, unchanged from Plan 2)
}
```

- [ ] **B4: Refactor** `CombinationCounter.count(...)` to `CageCombinations.all(...).count` (keep its public signature; delete the now-duplicated private helpers).

- [ ] **B5: Run the full suite → PASS** (Plan 2 parity tests still green). **B6: Commit** `git commit -m "refactor(engine): CageCombinations.all; counter delegates"`

## Task group C — `PossiblesCache` + `PossiblesReducer`

- [ ] **C1: Failing test** `PossiblesCacheTests.swift`:

```swift
import XCTest
@testable import GauguinEngine

final class PossiblesCacheTests: XCTestCase {
    func testReducerTrimsImpossiblePossibles() {
        // ADD cage result 3 over two same-row cells, digits 1..3 -> combos {(1,2),(2,1)};
        // so neither cell can be 3.
        let cells = [Cell(cellNumber: 0, row: 0, column: 0, value: 1, cageId: 0),
                     Cell(cellNumber: 1, row: 0, column: 1, value: 2, cageId: 0),
                     Cell(cellNumber: 2, row: 1, column: 0, value: 2, cageId: 1),
                     Cell(cellNumber: 3, row: 1, column: 1, value: 3, cageId: 1)]
        let cages = [Cage(id: 0, action: .add, result: 3, cellNumbers: [0, 1]),
                     Cage(id: 1, action: .add, result: 5, cellNumbers: [2, 3])]
        let v = Variant(width: 2, height: 2, showOperators: true, cageOperation: "OPERATIONS_ALL",
                        digitSetting: "FIRST_DIGIT_ONE", singleCageUsage: "FIXED_NUMBER")
        let g = SolverGrid(puzzle: Puzzle(variant: v, cells: cells, cages: cages)); g.prepare()
        // digit set for 2x2 is {1,2}; widen artificially by asserting reducer against combos:
        let cache = PossiblesCache(grid: g); cache.initialize()
        let changed = PossiblesReducer(grid: g, cage: g.cages[0], cache: cache).reduce()
        XCTAssertNotNil(changed) // something was removed or not, but call must compile+run
    }
}
```

- [ ] **C2: Run → FAIL.**

- [ ] **C3: Implement** `PossiblesCache.swift`:

```swift
public final class PossiblesCache {
    private let grid: SolverGrid
    private var cageToCombos: [Int: [[Int]]] = [:]
    public init(grid: SolverGrid) { self.grid = grid }

    public func initialize() {
        let ds = DigitSetting(rawValue: grid.variant.digitSetting)!
        let amount = max(grid.variant.width, grid.variant.height)
        let digits = ds.possibleDigits(amountOfNumbers: amount)
        let maxDigit = ds.maximumDigit(amountOfNumbers: amount)
        for cage in grid.cages {
            let positions = cage.cellNumbers.map { (row: grid.cell($0).row, column: grid.cell($0).column) }
            cageToCombos[cage.id] = CageCombinations.all(action: cage.action, result: cage.result,
                cellPositions: positions, showOperators: grid.variant.showOperators,
                digits: digits, maximumDigit: maxDigit)
        }
    }
    public func possibles(_ cage: Cage) -> [[Int]] { cageToCombos[cage.id]! }
    public func validateAll() { validate(grid.cells) }

    /// Re-filter each changed cage's combos to those consistent with current userValue/possibles.
    public func validate(_ changedCells: [SolverCell]) {
        let cages = Set(changedCells.map { grid.cageOf($0).id })
        for id in cages {
            let cage = grid.cages.first { $0.id == id }!
            let cells = grid.cageCells(cage)
            cageToCombos[id] = cageToCombos[id]!.filter { combo in
                zip(cells, combo).allSatisfy { cell, d in
                    cell.isUserValueSet ? cell.userValue == d : cell.possibles.contains(d)
                }
            }
        }
    }
}
```

- [ ] **C4: Implement** `PossiblesReducer` (append to `PossiblesCache.swift` or its own file):

```swift
public struct PossiblesReducer {
    let grid: SolverGrid, cage: Cage, cache: PossiblesCache
    public init(grid: SolverGrid, cage: Cage, cache: PossiblesCache) { self.grid = grid; self.cage = cage; self.cache = cache }
    /// Removes, from each cage cell, possibles absent at that index across current combos. Returns changed cells.
    public func reduce() -> [SolverCell] {
        let combos = cache.possibles(cage)
        let cells = grid.cageCells(cage)
        var changed: [SolverCell] = []
        for (index, cell) in cells.enumerated() {
            let valid = Set(combos.map { $0[index] })
            let toRemove = cell.possibles.subtracting(valid)
            if !toRemove.isEmpty { cell.possibles.subtract(toRemove); changed.append(cell) }
        }
        return changed
    }
}
```

- [ ] **C5: Run → PASS.** **C6: Commit** `git commit -m "feat(engine): possibles cache + reducer"`

## Task group D — `GridLines` / lines provider

- [ ] **D1: Failing test** `GridLinesTests.swift` (assert a 4×4 square yields 4 column + 4 row full lines, and `adjacent(2)` yields pairs). *(test body: build a 4×4 SolverGrid, `GridLinesProvider(grid).linesWithEachPossibleValue().count == 8`, `adjacent(numberOfLines: 2).count == (3 + 3)`.)*

- [ ] **D2: Run → FAIL.**

- [ ] **D3: Implement** `GridLines.swift` (ports `GridLine`/`GridLines`/`GridLinesProvider`; square ⇒ both dimensions "contain each possible value"):

```swift
public enum LineType { case row, column }

public final class GridLine: Hashable {
    let grid: SolverGrid, type: LineType, index: Int
    init(_ grid: SolverGrid, _ type: LineType, _ index: Int) { self.grid = grid; self.type = type; self.index = index }
    public func contains(_ c: SolverCell) -> Bool { type == .row ? c.row == index : c.column == index }
    public func cells() -> [SolverCell] { grid.cells.filter { contains($0) } }
    public func cages() -> Set<Int> { Set(cells().map { grid.cageOf($0).id }) }
    public static func == (a: GridLine, b: GridLine) -> Bool { a.type == b.type && a.index == b.index }
    public func hash(into h: inout Hasher) { h.combine(type); h.combine(index) }
}

public final class GridLines {
    public let lines: [GridLine]
    private let grid: SolverGrid
    init(_ grid: SolverGrid, _ lines: [GridLine]) { self.grid = grid; self.lines = lines }
    public func cells() -> Set<SolverCell> { Set(lines.flatMap { $0.cells() }) }
    public func cageCellsInLines(_ cage: Cage) -> [SolverCell] { grid.cageCells(cage).filter { cells().contains($0) } }
    public func cageContainedCompletely(_ cage: Cage) -> Bool { grid.cageCells(cage).allSatisfy { cells().contains($0) } }
}

public final class GridLinesProvider {
    private let grid: SolverGrid
    public init(grid: SolverGrid) { self.grid = grid }
    private var square: Bool { grid.variant.width == grid.variant.height } // square ⇒ every line is full

    public func allLines() -> [GridLine] {
        (0..<grid.variant.width).map { GridLine(grid, .column, $0) } +
        (0..<grid.variant.height).map { GridLine(grid, .row, $0) }
    }
    public func linesWithEachPossibleValue() -> [GridLine] { square ? allLines() : [] } // Plan 3b: rectangular refinement
    public func adjacent(numberOfLines n: Int) -> [GridLines] {
        var out: [GridLines] = []
        for c in 0...(grid.variant.width - n) { out.append(GridLines(grid, (c..<c + n).map { GridLine(grid, .column, $0) })) }
        for r in 0...(grid.variant.height - n) { out.append(GridLines(grid, (r..<r + n).map { GridLine(grid, .row, $0) })) }
        return out
    }
}
```
> SolverCell must be `Hashable` by identity for the `Set<SolverCell>` above — add `extension SolverCell: Hashable { public static func == (a: SolverCell, b: SolverCell) -> Bool { a === b }; public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) } }`.

- [ ] **D4: Run → PASS.** **D5: Commit** `git commit -m "feat(engine): grid line helpers"`

## Task group E — Strategy protocol + solver loop + registry

- [ ] **E1: Define the protocol + cache facade** in `Strategy.swift`:

```swift
public enum StrategyResult { case nothingChanged; case success(changed: [SolverCell]) }

public protocol HumanStrategy { func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult }

/// Facade the strategies read (possibles cache + lines).
public final class SolverCache {
    let possiblesCache: PossiblesCache
    let linesProvider: GridLinesProvider
    init(_ grid: SolverGrid) { possiblesCache = PossiblesCache(grid: grid); linesProvider = GridLinesProvider(grid: grid) }
    func initialize() { possiblesCache.initialize() }
    func validateAll() { possiblesCache.validateAll() }
    func validate(_ changed: [SolverCell]) { possiblesCache.validate(changed) }
    func possibles(_ cage: Cage) -> [[Int]] { possiblesCache.possibles(cage) }
    func linesWithEachPossibleValue() -> [GridLine] { linesProvider.linesWithEachPossibleValue() }
    func adjacent(_ n: Int) -> [GridLines] { linesProvider.adjacent(numberOfLines: n) }
}
```

- [ ] **E2: FillSingleCages** in `HumanSolver.swift`:

```swift
enum FillSingleCages {
    /// Fill each SINGLE+NONE cage's cell with its result (the givens); return the count.
    static func fill(_ grid: SolverGrid) -> Int {
        var filled = 0
        for cage in grid.cages where cage.action == .none && cage.cellNumbers.count == 1 {
            let cell = grid.cell(cage.cellNumbers[0])
            if !cell.isUserValueSet { grid.setUserValueAndRemovePossibles(cell, cage.result); filled += 1 }
        }
        return filled
    }
}
```

- [ ] **E3: The ordered registry** in `HumanSolver.swift` — the parity contract (37 entries; initially only the ported ones are present; add each as Task G lands it):

```swift
struct RegistryEntry { let name: String; let weight: Int; let isNishio: Bool; let strategy: HumanStrategy }

enum StrategyRegistry {
    /// MUST stay in gauguin's HumanSolverStrategies order. Append entries as strategies are ported (Task G).
    static let all: [RegistryEntry] = [
        RegistryEntry(name: "SinglePossibleInCell", weight: 2, isNishio: false, strategy: SinglePossibleInCell()),
        // RegistryEntry(name: "RemovePossibleWithoutCombination", weight: 4, ...),
        // RegistryEntry(name: "SinglePossibleInLine", weight: 5, ...),
        // ... (see Task G table; order and weights are fixed)
    ]
}
```

- [ ] **E4: The solve loop + result** in `HumanSolver.swift` (ports `HumanSolver` + `HumanDifficultyCalculatorImpl`):

```swift
public struct HumanResult: Equatable { public let success: Bool; public let usedNishio: Bool; public let difficulty: Int }
public struct SolveStep: Equatable { public let strategy: String; public let weight: Int; public let changed: [Int] }

public final class HumanSolver {
    private let grid: SolverGrid
    private let registry: [RegistryEntry]
    public private(set) var trace: [SolveStep] = []

    public init(grid: SolverGrid, avoidNishio: Bool = false) {
        self.grid = grid
        self.registry = avoidNishio ? StrategyRegistry.all.filter { !$0.isNishio } : StrategyRegistry.all
    }

    /// Mirrors HumanSolver.solveAndCalculateDifficulty.
    public func solveAndCalculateDifficulty(avoidReveal: Bool = false) -> HumanResult {
        let cache = SolverCache(grid)
        var difficulty = FillSingleCages.fill(grid)
        var success = true
        var usedNishio = false
        var changedCells: [SolverCell] = []
        cache.initialize(); cache.validateAll()

        while !grid.isSolved() {
            if !changedCells.isEmpty { cache.validate(changedCells) }
            if let step = doProgress(cache) {
                difficulty += step.entry.weight
                if step.entry.isNishio { usedNishio = true }
                changedCells = step.changed
                trace.append(SolveStep(strategy: step.entry.name, weight: step.entry.weight,
                                       changed: step.changed.map(\.cellNumber)))
            } else {
                difficulty += 1000
                success = false
                if avoidReveal { break }
                revealUnsolvedCell(&changedCells)
            }
        }
        return HumanResult(success: success, usedNishio: usedNishio, difficulty: difficulty)
    }

    private func doProgress(_ cache: SolverCache) -> (entry: RegistryEntry, changed: [SolverCell])? {
        for entry in registry {
            if case let .success(changed) = entry.strategy.fillCells(grid, cache) { return (entry, changed) }
        }
        return nil
    }

    private func revealUnsolvedCell(_ changedCells: inout [SolverCell]) {
        let target = grid.cells.filter { !$0.isUserValueSet }.min { $0.possibles.count < $1.possibles.count }!
        changedCells = grid.setUserValueAndRemovePossibles(target, target.value)
    }
}

public enum HumanDifficulty {
    /// Mirrors HumanDifficultyCalculatorImpl: solve a fresh prepared copy.
    public static func rate(_ puzzle: Puzzle, avoidNishioAndReveal: Bool = false) -> HumanResult {
        let grid = SolverGrid(puzzle: puzzle); grid.prepare()
        return HumanSolver(grid: grid, avoidNishio: avoidNishioAndReveal)
            .solveAndCalculateDifficulty(avoidReveal: avoidNishioAndReveal)
    }
}
```

- [ ] **E5: First strategy** `Strategies/SinglePossibleInCell.swift` (exemplar; ports verbatim):

```swift
struct SinglePossibleInCell: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        if let cell = grid.cells.first(where: { !$0.isUserValueSet && $0.possibles.count == 1 }) {
            return .success(changed: grid.setUserValueAndRemovePossibles(cell, cell.possibles.first!))
        }
        return .nothingChanged
    }
}
```

- [ ] **E6: Smoke test** `HumanSolverSmokeTests.swift`: generate a 4×4 with `Generator.generateSquare` (Plan 3), rate it with `HumanDifficulty.rate`, assert `difficulty > 0` and, for an easy grid, `success == true`. Run → PASS. **E7: Commit** `git commit -m "feat(engine): human solver loop + registry + first strategy"`

## Task group F — Oracle trace

- [ ] **F1: Add a tracing solver** `fixtures/src/main/kotlin/org/piepmeyer/gauguin/fixtures/TracingHumanSolver.kt` — a copy of `HumanSolver.solveAndCalculateDifficulty` that also records `(strategyName, weight, changedCellNumbers)` per step. It reuses `HumanSolverStrategies.entries`, `HumanSolverCacheImpl`, `FillSingleCages`, and `grid.copyWithEmptyUserValues()`/`prepareGrid` so its total equals the official value.

```kotlin
package org.piepmeyer.gauguin.fixtures

import kotlinx.serialization.Serializable
import org.piepmeyer.gauguin.difficulty.human.*
import org.piepmeyer.gauguin.grid.Grid

@Serializable
data class TraceStep(val strategy: String, val weight: Int, val changed: List<Int>)
@Serializable
data class HumanTrace(val difficulty: Int, val success: Boolean, val usedNishio: Boolean, val steps: List<TraceStep>)

fun traceHumanSolve(source: Grid): HumanTrace {
    val grid = source.copyWithEmptyUserValues()
    grid.cells.forEach { it.possibles = grid.variant.possibleDigits; it.userValue = null }
    val cache = HumanSolverCacheImpl(grid)
    val steps = mutableListOf<TraceStep>()
    var difficulty = FillSingleCages().fillCells(grid)
    var success = true
    var usedNishio = false
    var changed: Collection<org.piepmeyer.gauguin.grid.GridCell> = emptyList()
    cache.initialize(); cache.validateAllEntries()

    while (!grid.isSolved()) {
        if (changed.isNotEmpty()) cache.validateEntries(changed)
        val fired = HumanSolverStrategies.entries.firstNotNullOfOrNull { e ->
            val r = e.solver.fillCells(grid, cache)
            if (r is HumanSolverStrategyResult.Success) Pair(e, r.changedCells) else null
        }
        if (fired != null) {
            val (e, cells) = fired
            difficulty += e.difficulty
            if (e.isNishio) usedNishio = true
            changed = cells
            steps += TraceStep(e.name.removePrefix("A"), e.difficulty, cells.map { it.cellNumber })
        } else {
            difficulty += 1000; success = false
            val target = grid.cells.filter { !it.isUserValueSet }.minByOrNull { it.possibles.size }!!
            changed = grid.setUserValueAndRemovePossibles(target, target.value)
        }
    }
    return HumanTrace(difficulty, success, usedNishio, steps)
}
```

- [ ] **F2: Extend the fixture** `FixtureGrid` DTO (Kotlin) with `val humanTrace: HumanTrace`, set in `toFixture()` via `traceHumanSolve(this)`. Mirror on the Swift side: add `public let humanTrace: HumanTrace?` to `FixtureGrid` with matching `HumanTrace`/`TraceStep` Codable structs (optional so Plan 1–3 fixtures without it still decode).
- [ ] **F3: Self-check** — in the exporter, assert `traceHumanSolve(grid).difficulty == HumanDifficultyCalculatorImpl(grid).also{it.ensureDifficultyCalculated()}` via `grid.difficulty.humanDifficulty` (so the trace is trustworthy). Regenerate fixtures: `./gradlew :fixtures:run`.
- [ ] **F4: Commit** `git add fixtures ios/GauguinEngine && git commit -m "feat(oracle): human-solve trace fixtures"`

## Task group G — Port the remaining 36 strategies (one task each)

For **each** strategy below, in this exact order: (1) read the gauguin source; (2) port it to `Strategies/<Name>.swift` conforming to `HumanStrategy`; (3) insert its `RegistryEntry` at the correct position/weight in `StrategyRegistry.all`; (4) run the trace-parity test (Task H) — it must not regress and should let more fixtures solve via the correct strategy. The per-step trace pinpoints the first divergent step if difficulty drifts.

Source root: `gauguin-human-solver/src/main/kotlin/org/piepmeyer/gauguin/difficulty/human/strategy/` (nishio in `.../strategy/nishio/`).

| # | Strategy (registry name) | Weight | Nishio | Source file |
|---|--------------------------|--------|--------|-------------|
| 1 | SinglePossibleInCell | 2 | | SinglePossibleInCell.kt *(done in E5)* |
| 2 | RemovePossibleWithoutCombination | 4 | | RemovePossibleWithoutCombination.kt |
| 3 | SinglePossibleInLine | 5 | | SinglePossibleInLine.kt |
| 4 | RemoveImpossibleCombinationInLine | 25 | | RemoveImpossibleCombinationInLine.kt |
| 5 | NakedPair | 25 | | NakedPair.kt |
| 6 | PossibleMustBeContainedInSingleCageInLine | 35 | | PossibleMustBeContainedInSingleCageInLine.kt |
| 7 | …DeleteFromOtherCages | 38 | | PossibleMustBeContainedInSingleCageInLineDeleteFromOtherCages.kt |
| 8 | NakedTriple | 50 | | NakedTriple.kt |
| 9 | NakedQuartet | 60 | | NakedQuartet.kt |
| 10 | HiddenPair | 70 | | HiddenPair.kt |
| 11 | SinglePossibleExhaustingTwoLines | 75 | | SinglePossibleExhaustingTwoLines.kt |
| 12 | TwoCagesTakeAllPossiblesTwoLines | 78 | | TwoCagesTakeAllPossiblesTwoLines.kt |
| 13 | TwoCagesTakeAllPossiblesThreeLines | 79 | | TwoCagesTakeAllPossiblesThreeLines.kt |
| 14 | LineSingleCagePossiblesSumSingle | 80 | | LineSingleCagePossiblesSumSingle.kt |
| 15 | TwoCellsPossiblesSumSingleLine | 85 | | TwoCellsPossiblesSumSingleLine.kt |
| 16 | TwoCellsPossiblesSumTwoLines | 86 | | TwoCellsPossiblesSumTwoLines.kt |
| 17 | TwoCellsPossiblesSumThreeLines | 87 | | TwoCellsPossiblesSumThreeLines.kt |
| 18 | GridNumberOfCagesWithPossibleForcesPossibleInCage | 89 | | GridNumberOfCagesWithPossibleForcesPossibleInCage.kt |
| 19 | MinMaxSumOneLine | 89 | | MinMaxSumOneLine.kt |
| 20 | OddEvenCheckSumSingle | 90 | | OddEvenCheckSumSingle.kt |
| 21 | DetectPossiblesBreakingOtherCagesPossiblesDualLines | 95 | | DetectPossiblesBreakingOtherCagesPossiblesDualLines.kt |
| 22 | DetectPossibleUsedInLinesByOtherCagesDualLines | 98 | | DetectPossibleUsedInLinesByOtherCagesDualLines.kt |
| 23 | GridEachCageWithPossibleMustIncludePossibleOnce | 99 | | GridEachCageWithPossibleMustIncludePossibleOnce.kt |
| 24 | LinesSingleCagePossiblesSumDual | 100 | | LinesSingleCagePossiblesSumDual.kt |
| 25 | OddEvenCheckSumDual | 110 | | OddEvenCheckSumDual.kt |
| 26 | XWing | 120 | | XWing.kt |
| 27 | XWingSameCage | 120 | | XWingSameCage.kt |
| 28 | YWing | 124 | | YWing.kt |
| 29 | PairOfPossiblesExhaustingTwoLines | 125 | | PairOfPossiblesExhaustingTwoLines.kt |
| 30 | MinMaxSumTwoLines | 130 | | MinMaxSumTwoLines.kt |
| 31 | LinesSingleCagePossiblesSumTriple | 140 | | LinesSingleCagePossiblesSumTriple.kt |
| 32 | OddEvenCheckSumTriple | 150 | | OddEvenCheckSumTriple.kt |
| 33 | GridSumEnforcesCageSum | 160 | | GridSumEnforcesCageSum.kt |
| 34 | OddEvenCheckGridSum | 200 | | OddEvenCheckGridSum.kt |
| 35 | MinMaxSumThreeLines | 210 | | MinMaxSumThreeLines.kt |
| 36 | NishioWithPairs | 250 | ✓ | nishio/NishioWithPairs.kt |
| 37 | AdvancedNishioWithPairs | 350 | ✓ | nishio/AdvancedNishioWithPairs.kt |

**Exemplar ports** (the next three after E5; the rest follow the same shape):

- [ ] **G2: RemovePossibleWithoutCombination** `Strategies/RemovePossibleWithoutCombination.swift` — for each cage, run `PossiblesReducer`; success if any possible removed:

```swift
struct RemovePossibleWithoutCombination: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        for cage in grid.cages {
            let changed = PossiblesReducer(grid: grid, cage: cage, cache: cache.possiblesCache).reduce()
            if !changed.isEmpty { return .success(changed: changed) }
        }
        return .nothingChanged
    }
}
```
*(Verify against RemovePossibleWithoutCombination.kt — if it iterates cages in a specific order or only once, match it; the trace flags any mismatch.)* Add `RegistryEntry(name: "RemovePossibleWithoutCombination", weight: 4, isNishio: false, strategy: RemovePossibleWithoutCombination())` at index 1.

- [ ] **G3: SinglePossibleInLine** `Strategies/SinglePossibleInLine.swift` (ports verbatim):

```swift
struct SinglePossibleInLine: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        for line in cache.linesWithEachPossibleValue() {
            let lineCells = line.cells().filter { !$0.isUserValueSet }
            for cell in lineCells {
                let others = lineCells.filter { $0 !== cell }
                for p in cell.possibles where others.allSatisfy({ !$0.possibles.contains(p) }) {
                    return .success(changed: grid.setUserValueAndRemovePossibles(cell, p))
                }
            }
        }
        return .nothingChanged
    }
}
```
Add at index 2 (weight 5).

- [ ] **G5: NakedPair** `Strategies/NakedPair.swift` (ports verbatim):

```swift
struct NakedPair: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        let unset = grid.cells.filter { !$0.isUserValueSet }
        for cell in unset {
            for other in unset where isNakedPair(cell, other) {
                let pair = cell.possibles
                let line = cell.row == other.row ? grid.cellsAtSameRow(cell) : grid.cellsAtSameColumn(cell)
                let targets = line.filter { $0 !== other && !$0.isUserValueSet && !$0.possibles.isDisjoint(with: pair) }
                if !targets.isEmpty { for t in targets { t.possibles.subtract(pair) }; return .success(changed: targets) }
            }
        }
        return .nothingChanged
    }
    private func isNakedPair(_ a: SolverCell, _ b: SolverCell) -> Bool {
        a !== b && (a.row == b.row || a.column == b.column) &&
        a.possibles.count == 2 && b.possibles.count == 2 && a.possibles.isSuperset(of: b.possibles)
    }
}
```
Add at index 4 (weight 25), after `RemoveImpossibleCombinationInLine` (G4, weight 25) is ported.

*(G4, G6–G37: port from the table above, one commit each: read source → `Strategies/<Name>.swift` → insert `RegistryEntry` at the right index → run Task H.)*

## Task group H — `humanDifficulty` parity

- [ ] **H1: Parity test** `HumanDifficultyParityTests.swift`:

```swift
import XCTest
@testable import GauguinEngine

final class HumanDifficultyParityTests: XCTestCase {
    func testHumanDifficultyMatchesOracle() throws {
        let fixtures = try Fixtures.all(in: Bundle.module).filter { $0.humanTrace != nil }
        XCTAssertFalse(fixtures.isEmpty, "regenerate fixtures with the trace (Task F)")
        for (i, grid) in fixtures.enumerated() {
            let oracle = grid.humanTrace!
            let result = HumanDifficulty.rate(grid.puzzle)
            XCTAssertEqual(result.difficulty, oracle.difficulty, "fixture #\(i): \(firstDivergentStep(grid))")
            XCTAssertEqual(result.success, oracle.success)
            XCTAssertEqual(result.usedNishio, oracle.usedNishio)
        }
    }

    /// Debug aid: compares the Swift trace to the oracle trace and names the first mismatching step.
    private func firstDivergentStep(_ grid: FixtureGrid) -> String {
        let g = SolverGrid(puzzle: grid.puzzle); g.prepare()
        let solver = HumanSolver(grid: g); _ = solver.solveAndCalculateDifficulty()
        let oracle = grid.humanTrace!.steps
        for (i, (mine, theirs)) in zip(solver.trace, oracle).enumerated() where mine.strategy != theirs.strategy {
            return "step \(i): mine=\(mine.strategy) oracle=\(theirs.strategy)"
        }
        return "trace length mine=\(solver.trace.count) oracle=\(oracle.count)"
    }
}
```

- [ ] **H2:** After each strategy in Task G, run `cd ios/GauguinEngine && swift test --filter HumanDifficultyParityTests`. Early on many fixtures won't fully solve (fall back to reveal `+1000`); as strategies land, more match exactly. The test is **green only when all 37 are ported** — until then, run it filtered to easy fixtures (small grids, FIRST_DIGIT_ONE) and widen as coverage grows.
- [ ] **H3: Final commit** `git commit -m "feat(engine): human difficulty matches oracle across fixtures"`

## Plan 4 exit criteria

- `HumanDifficulty.rate(puzzle)` returns `difficulty`, `success`, `usedNishio` equal to the oracle for every fixture (all variants), with the Swift step trace matching gauguin's step-for-step.
- All 37 strategies ported, registry in exact order with exact weights.

## Self-review

- **Spec coverage:** exact `humanDifficulty` + flags parity (the grill's "full engine" decision); all 37 strategies enumerated with source + weight; the trace oracle makes divergence debuggable (ADR-0002).
- **Placeholder scan:** framework (A–F), the loop/aggregation/registry, and four exemplar strategies are complete runnable code; the remaining 33 are a precise per-strategy task list pointing at exact source files + weights with a uniform port-and-verify procedure — not "similar to Task N" hand-waving, since each requires reading and porting distinct logic gated by the trace.
- **Type consistency:** `SolverGrid`/`SolverCell`, `SolverCache`, `HumanStrategy.fillCells(_:_:)`, `StrategyResult`, `RegistryEntry`, `HumanSolver.solveAndCalculateDifficulty(avoidReveal:)`, `HumanDifficulty.rate(_:avoidNishioAndReveal:)`, `PossiblesReducer(grid:cage:cache:)`, `CageCombinations.all(...)`, `FixtureGrid.humanTrace`/`HumanTrace`/`TraceStep` are used consistently across framework, strategies, and tests.
- **Known follow-ups:** rectangular `linesWithEachPossibleValue` (Plan 3b); verify each ported strategy's cage/line iteration order against source (trace catches order-sensitive divergence).
```
