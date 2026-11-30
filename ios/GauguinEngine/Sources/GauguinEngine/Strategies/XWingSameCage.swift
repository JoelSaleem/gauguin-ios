/// Two cage cells (different row+col) sharing the same 2 possibles that every combo assigns as a XOR pair ⇒
/// remove those possibles from the two cells seen by both. Ports XWingSameCage.kt (weight 120).
struct XWingSameCage: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        for cage in grid.cages {
            let cageCells = grid.cageCells(cage)
            let twoPoss = cageCells.filter { $0.possibles.count == 2 }
            for first in twoPoss {
                for second in twoPoss where first !== second && first.possibles == second.possibles
                    && first.column != second.column && first.row != second.row {
                    let i1 = cageCells.firstIndex { $0 === first }!, i2 = cageCells.firstIndex { $0 === second }!
                    let vals = first.possibles.sorted(); let p1 = vals[0], p2 = vals[1]
                    let xor = cache.possibles(cage).allSatisfy {
                        ($0[i1] == p1 && $0[i2] == p2) || ($0[i1] == p2 && $0[i2] == p1)
                    }
                    guard xor else { continue }
                    var changed: [SolverCell] = []
                    for wing in [grid.cellAt(first.row, second.column), grid.cellAt(second.row, first.column)]
                        where wing.possibles.contains(p1) || wing.possibles.contains(p2) {
                        wing.possibles.remove(p1); wing.possibles.remove(p2); changed.append(wing)
                    }
                    if !changed.isEmpty { return .success(changed: changed) }
                }
            }
        }
        return .nothingChanged
    }
}
