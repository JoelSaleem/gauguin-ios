/// If every combination of a cage places some digit within the line, remove that digit from the line's other cells.
/// Ports PossibleMustBeContainedInSingleCageInLineDeleteFromOtherCages.kt (weight 38).
struct PossibleMustBeContainedInSingleCageInLineDeleteFromOtherCages: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        for line in cache.allLines() {
            for cage in line.cageObjects() where grid.cageCells(cage).contains(where: { !$0.isUserValueSet }) {
                let cageCells = grid.cageCells(cage)
                let inLineIdx = cageCells.indices.filter { line.contains(cageCells[$0]) }
                let validInLine = cache.possibles(cage).map { combo in inLineIdx.map { combo[$0] } }
                guard !validInLine.isEmpty else { continue }
                let alwaysInLine = grid.digitSet.filter { d in validInLine.allSatisfy { $0.contains(d) } }
                for cell in line.cells() where grid.cageOf(cell).id != cage.id && !cell.isUserValueSet {
                    for d in alwaysInLine where cell.possibles.contains(d) {
                        cell.possibles.remove(d)
                        return .success(changed: [cell])
                    }
                }
            }
        }
        return .nothingChanged
    }
}
