/// Ports EvenOddSumUtils.kt (*InCells variants). Uses Kotlin-style non-negative mod for negative digit sets.
enum EvenOddSumUtils {
    static func mod2(_ x: Int) -> Int { ((x % 2) + 2) % 2 }

    static func hasOnlyEvenOrOddSums(_ grid: SolverGrid, _ cage: Cage, _ cache: SolverCache) -> Bool {
        let cc = grid.cageCells(cage)
        if (cage.action == .none && cc.count == 1) || cage.action == .add { return true }
        if cc.allSatisfy({ $0.isUserValueSet }) { return true }
        return Set(cache.possibles(cage).map { mod2($0.reduce(0, +)) }).count == 1
    }

    static func hasEvenSumsOnly(_ grid: SolverGrid, _ cage: Cage, _ cache: SolverCache) -> Bool {
        let cc = grid.cageCells(cage)
        if cage.action == .none, cc.count == 1 { return mod2(cc[0].value) == 0 }
        if cage.action == .add { return mod2(cage.result) == 0 }
        if cc.allSatisfy({ $0.isUserValueSet }) { return mod2(cc.compactMap { $0.userValue }.reduce(0, +)) == 0 }
        return cache.possibles(cage).map { mod2($0.reduce(0, +)) }.allSatisfy { $0 == 0 }
    }

    static func hasOnlyEvenOrOddSumsInCells(_ grid: SolverGrid, _ cage: Cage, _ lines: GridLines, _ cache: SolverCache) -> Bool {
        let cc = grid.cageCells(cage)
        if cage.action == .none, cc.count == 1, lines.contains(cc[0]) { return true }
        let parities = Set(lines.allPossiblesInLines(cage, cache).map { mod2($0.reduce(0, +)) })
        return parities.count == 1
    }

    static func hasEvenSumsOnlyInCells(_ grid: SolverGrid, _ cage: Cage, _ lines: GridLines, _ cache: SolverCache) -> Bool {
        let cc = grid.cageCells(cage)
        if cage.action == .none, cc.count == 1 {
            return lines.contains(cc[0]) ? mod2(cc[0].value) == 0 : false
        }
        let filtered = lines.cageCellsInLines(cage)
        if filtered.allSatisfy({ $0.isUserValueSet }) {
            return mod2(filtered.compactMap { $0.userValue }.reduce(0, +)) == 0
        }
        return lines.allPossiblesInLines(cage, cache).map { mod2($0.reduce(0, +)) }.allSatisfy { $0 == 0 }
    }
}
