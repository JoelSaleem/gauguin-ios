/// For a cage fully within two lines: a digit appearing exactly twice in some combo (and never once in any combo)
/// can't be used twice if another line-cage forces that digit ⇒ drop the twice-using combos.
/// Ports DetectPossiblesBreakingOtherCagesPossiblesDualLines.kt (weight 95).
struct DetectPossiblesBreakingOtherCagesPossiblesDualLines: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        for dualLines in cache.adjacent(2) {
            let contained = dualLines.cageObjects().filter { cage in
                let cc = grid.cageCells(cage)
                return cc.allSatisfy { $0.isUserValueSet || dualLines.contains($0) } && cc.contains { !$0.isUserValueSet }
            }
            for cage in contained {
                let combos = cache.possibles(cage)
                let cageCells = grid.cageCells(cage)
                for combo in combos {
                    let dbl = dualPossibles(combo, combos, cageCells)
                    if !dbl.isEmpty,
                       reduceBreaking(dbl, combos, cage, cageCells, contained, grid, cache) {
                        return .success(changed: cageCells)
                    }
                }
            }
        }
        return .nothingChanged
    }

    /// Digits appearing exactly twice in `combo`, never exactly once across all combos, not already a userValue.
    /// Iterate in combo order (first appearance) to stay deterministic (mirrors Kotlin groupBy order).
    private func dualPossibles(_ combo: [Int], _ combos: [[Int]], _ cageCells: [SolverCell]) -> [Int] {
        var seen = Set<Int>()
        var out: [Int] = []
        for v in combo where !seen.contains(v) {
            seen.insert(v)
            guard combo.filter({ $0 == v }).count == 2 else { continue }
            guard !combos.contains(where: { $0.filter { $0 == v }.count == 1 }) else { continue }
            guard !cageCells.contains(where: { $0.userValue == v }) else { continue }
            out.append(v)
        }
        return out
    }

    private func reduceBreaking(_ dbls: [Int], _ combos: [[Int]], _ cage: Cage, _ cageCells: [SolverCell],
                               _ contained: [Cage], _ grid: SolverGrid, _ cache: SolverCache) -> Bool {
        for dbl in dbls {
            let others = contained.filter { $0.id != cage.id && !grid.cageCells($0).contains { $0.userValue == dbl } }
            for other in others where cache.possibles(other).allSatisfy({ $0.contains(dbl) }) {
                let keep = combos.filter { $0.filter { $0 == dbl }.count != 2 }
                if reduceCageToCombinations(grid, cage, keep) { return true }
            }
        }
        return false
    }
}
