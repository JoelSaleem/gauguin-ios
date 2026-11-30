/// Ports GridLineHelper.kt + PossiblesReducer.reduceToPossibleCombinations — shared by the multi-line strategies.
enum GridLineHelper {
    /// Cages touching the lines (via an unset in-line cell); each cage's combos projected onto ALL its in-line cells.
    static func intersectingCagesAndPossibleCombinations(
        _ lines: GridLines, _ grid: SolverGrid, _ cache: SolverCache
    ) -> (cages: [Cage], byId: [Int: Set<[Int]>]) {
        project(lines, grid, cache) { cc, idx in lines.contains(cc[idx]) }
    }

    /// Variant projecting onto UNSET in-line cells only.
    static func intersectingCagesAndPossibles(
        _ lines: GridLines, _ grid: SolverGrid, _ cache: SolverCache
    ) -> (cages: [Cage], byId: [Int: Set<[Int]>]) {
        project(lines, grid, cache) { cc, idx in !cc[idx].isUserValueSet && lines.contains(cc[idx]) }
    }

    private static func project(
        _ lines: GridLines, _ grid: SolverGrid, _ cache: SolverCache, keep: ([SolverCell], Int) -> Bool
    ) -> (cages: [Cage], byId: [Int: Set<[Int]>]) {
        let cages = lines.cageObjects().filter { cage in
            grid.cageCells(cage).contains { !$0.isUserValueSet && lines.contains($0) }
        }
        var byId: [Int: Set<[Int]>] = [:]
        for cage in cages {
            let cc = grid.cageCells(cage)
            let idxs = cc.indices.filter { keep(cc, $0) }
            byId[cage.id] = Set(cache.possibles(cage).map { combo in idxs.map { combo[$0] } })
        }
        return (cages, byId)
    }
}

/// Removes, from each cage cell, possibles absent at that index across `combos` (full-length combos). Returns if any removed.
/// Ports PossiblesReducer.reduceToPossibleCombinations.
@discardableResult
func reduceCageToCombinations(_ grid: SolverGrid, _ cage: Cage, _ combos: [[Int]]) -> Bool {
    let cells = grid.cageCells(cage)
    var found = false
    for idx in cells.indices {
        let different = Set(combos.map { $0[idx] })
        for p in cells[idx].possibles.sorted() where !different.contains(p) {
            cells[idx].possibles.remove(p)
            found = true
        }
    }
    return found
}
