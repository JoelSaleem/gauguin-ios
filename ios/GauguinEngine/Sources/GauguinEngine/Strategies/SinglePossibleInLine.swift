/// If a possible appears in only one cell of a full line, that cell must be it.
/// Ports SinglePossibleInLine.kt. possibles iterated sorted (ascending = Kotlin insertion order).
struct SinglePossibleInLine: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        for line in cache.linesWithEachPossibleValue() {
            let cells = line.cells()
            for cell in cells where !cell.isUserValueSet {
                let others = cells.filter { $0 !== cell }
                for p in cell.possibles.sorted() where others.allSatisfy({ !$0.possibles.contains(p) }) {
                    return .success(changed: grid.setUserValueAndRemovePossibles(cell, p))
                }
            }
        }
        return .nothingChanged
    }
}
