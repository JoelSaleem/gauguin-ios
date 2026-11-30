/// Two cells in a row/col sharing the same 2 possibles ⇒ remove that pair from the line's other cells.
/// Ports NakedPair.kt (weight 25).
struct NakedPair: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        let unset = grid.cells.filter { !$0.isUserValueSet }
        for cell in unset {
            for other in unset where isNakedPair(cell, other) {
                let pair = cell.possibles
                let line = cell.row == other.row ? grid.cellsAtSameRow(cell) : grid.cellsAtSameColumn(cell)
                let targets = line.filter { $0 !== other && !$0.isUserValueSet && !$0.possibles.isDisjoint(with: pair) }
                if !targets.isEmpty {
                    for t in targets { t.possibles.subtract(pair) }
                    return .success(changed: targets)
                }
            }
        }
        return .nothingChanged
    }

    private func isNakedPair(_ a: SolverCell, _ b: SolverCell) -> Bool {
        a !== b && (a.row == b.row || a.column == b.column) &&
            a.possibles.count == 2 && b.possibles.count == 2 && a.possibles.isSuperset(of: b.possibles)
    }
}
