/// If a possible appears in only one cage of a full line, restrict that cage to combinations placing it in the line.
/// Ports PossibleMustBeContainedInSingleCageInLine.kt (weight 35).
struct PossibleMustBeContainedInSingleCageInLine: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        for line in cache.linesWithEachPossibleValue() {
            let cells = line.cells()
            for singlePossible in grid.digitSet {
                let cageIds = Set(cells.filter { $0.possibles.contains(singlePossible) }.map { grid.cageOf($0).id })
                guard cageIds.count == 1, let cageId = cageIds.first else { continue }
                let cage = grid.cage(id: cageId)
                let cageCells = grid.cageCells(cage)
                let valid = cache.possibles(cage).filter { combo in
                    combo.indices.contains { combo[$0] == singlePossible && line.contains(cageCells[$0]) }
                }
                if !valid.isEmpty, deleteInSingleCage(cageCells, valid) {
                    return .success(changed: cageCells)
                }
            }
        }
        return .nothingChanged
    }

    private func deleteInSingleCage(_ cageCells: [SolverCell], _ valid: [[Int]]) -> Bool {
        for idx in cageCells.indices {
            let different = Set(valid.map { $0[idx] })
            for p in cageCells[idx].possibles.sorted() where !different.contains(p) {
                cageCells[idx].possibles.remove(p)
                return true
            }
        }
        return false
    }
}
