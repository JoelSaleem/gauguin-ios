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
        let cageIds = Set(changedCells.map { grid.cageOf($0).id })
        for id in cageIds {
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
