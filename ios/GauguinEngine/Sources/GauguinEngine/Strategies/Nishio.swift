/// Nishio (guessing): try each possible of a 2-possible cell; a contradiction eliminates it, a full solve wins.
/// Ports NishioWithPairs.kt (weight 250).
struct NishioWithPairs: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        let byCage = Dictionary(uniqueKeysWithValues: grid.cages.map { ($0.id, cache.possibles($0)) })
        for cell in grid.cells where cell.possibles.count == 2 {
            for possible in cell.possibles.sorted() {
                let core = NishioCore(grid: grid, possiblesByCage: byCage, cell: cell, possible: possible)
                let result = core.tryWithNishio()
                if result.hasFindings { return .success(changed: core.applyFindings(result)) }
            }
        }
        return .nothingChanged
    }
}

/// Same as NishioWithPairs but for cells with more than two possibles. Ports AdvancedNishioWithPairs.kt (weight 350).
struct AdvancedNishioWithPairs: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        let byCage = Dictionary(uniqueKeysWithValues: grid.cages.map { ($0.id, cache.possibles($0)) })
        for cell in grid.cells where cell.possibles.count > 2 {
            for possible in cell.possibles.sorted() {
                let core = NishioCore(grid: grid, possiblesByCage: byCage, cell: cell, possible: possible)
                let result = core.tryWithNishio()
                if result.hasFindings { return .success(changed: core.applyFindings(result)) }
            }
        }
        return .nothingChanged
    }
}
