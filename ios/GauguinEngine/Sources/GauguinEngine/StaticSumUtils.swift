/// Ports StaticSumUtils.kt (the *InCells variants, specialised to a GridLines membership test).
enum StaticSumUtils {
    static func hasStaticSumInLines(_ grid: SolverGrid, _ cage: Cage, _ lines: GridLines, _ cache: SolverCache) -> Bool {
        let cageCells = grid.cageCells(cage)
        if cage.action == .none, cageCells.count == 1, lines.contains(cageCells[0]) { return true }
        let sums = Set(cache.possibles(cage).map { combo in
            cageCells.indices.filter { lines.contains(cageCells[$0]) }.map { combo[$0] }.reduce(0, +)
        })
        return sums.count == 1
    }

    static func staticSumInLines(_ grid: SolverGrid, _ cage: Cage, _ lines: GridLines, _ cache: SolverCache) -> Int {
        let cageCells = grid.cageCells(cage)
        if cage.action == .none, cageCells.count == 1 {
            return lines.contains(cageCells[0]) ? cageCells[0].value : 0
        }
        let filtered = cageCells.filter { lines.contains($0) }
        if filtered.allSatisfy({ $0.isUserValueSet }) {
            return filtered.compactMap { $0.userValue }.reduce(0, +)
        }
        let combo = cache.possibles(cage).first!
        return cageCells.indices.filter { lines.contains(cageCells[$0]) }.map { combo[$0] }.reduce(0, +)
    }
}
