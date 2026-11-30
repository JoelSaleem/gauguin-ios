/// Four cells in a line sharing exactly 4 possibles ⇒ remove those from the line's other cells.
/// Ports NakedQuartet.kt (weight 60).
struct NakedQuartet: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        for line in cache.allLines() {
            let lineCells = line.cells()
            let relevant = lineCells.filter { !$0.isUserValueSet && $0.possibles.count <= 4 }
            guard relevant.count >= 4 else { continue }
            for a in relevant {
                for b in relevant where b !== a {
                    for c in relevant where c !== a && c !== b {
                        for d in relevant where d !== a && d !== b && d !== c {
                            let possibles = a.possibles.union(b.possibles).union(c.possibles).union(d.possibles)
                            guard possibles.count == 4 else { continue }
                            let targets = lineCells.filter {
                                $0 !== a && $0 !== b && $0 !== c && $0 !== d
                                    && !$0.isUserValueSet && !$0.possibles.isDisjoint(with: possibles)
                            }
                            if !targets.isEmpty {
                                for t in targets { t.possibles.subtract(possibles) }
                                return .success(changed: targets)
                            }
                        }
                    }
                }
            }
        }
        return .nothingChanged
    }
}
