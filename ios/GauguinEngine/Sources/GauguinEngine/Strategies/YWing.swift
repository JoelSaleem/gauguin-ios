/// Pivot + two wing cells (each 2 possibles) where the wings share a value the pivot doesn't ⇒ remove that shared
/// value from the opposite-corner cell. Ports YWing.kt (weight 124).
struct YWing: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        for x in 0..<grid.variant.width {
            for y in 0..<grid.variant.height {
                let pivot = grid.cellAt(y, x)
                guard pivot.possibles.count == 2 else { continue }
                for x2 in 0..<grid.variant.width {
                    for y2 in 0..<grid.variant.height {
                        let w1 = grid.cellAt(y, x2), w2 = grid.cellAt(y2, x), opp = grid.cellAt(y2, x2)
                        guard w1.possibles.count == 2, w2.possibles.count == 2 else { continue }
                        let i1 = pivot.possibles.intersection(w1.possibles)
                        let i2 = pivot.possibles.intersection(w2.possibles)
                        guard i1.count == 1, i2.count == 1, i1.first! != i2.first! else { continue }
                        let inter = w1.possibles.intersection(w2.possibles)
                        guard !inter.isEmpty, !opp.possibles.isDisjoint(with: inter) else { continue }
                        opp.possibles.subtract(inter)
                        return .success(changed: [opp])
                    }
                }
            }
        }
        return .nothingChanged
    }
}
