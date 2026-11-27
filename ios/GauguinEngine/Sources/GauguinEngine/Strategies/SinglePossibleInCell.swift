struct SinglePossibleInCell: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        if let cell = grid.cells.first(where: { !$0.isUserValueSet && $0.possibles.count == 1 }) {
            return .success(changed: grid.setUserValueAndRemovePossibles(cell, cell.possibles.first!))
        }
        return .nothingChanged
    }
}
