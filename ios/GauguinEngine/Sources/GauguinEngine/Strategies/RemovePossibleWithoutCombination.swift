/// Deletes one possible that appears in no combination of its cage (first such, then returns).
/// Ports RemovePossibleWithoutCombination.kt. possibles iterated sorted (ascending = Kotlin insertion order).
struct RemovePossibleWithoutCombination: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        for cage in grid.cages {
            let cells = grid.cageCells(cage)
            guard cells.contains(where: { !$0.isUserValueSet }) else { continue }
            let combos = cache.possibles(cage)
            for (index, cell) in cells.enumerated() where !cell.isUserValueSet {
                for p in cell.possibles.sorted() where !combos.contains(where: { $0[index] == p }) {
                    cell.possibles.remove(p)
                    return .success(changed: [cell])
                }
            }
        }
        return .nothingChanged
    }
}
