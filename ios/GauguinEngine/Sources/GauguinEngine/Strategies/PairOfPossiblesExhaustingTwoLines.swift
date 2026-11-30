/// A pair of digits forced to appear ≥N times across two lines limits how often a contained cage can hold them ⇒
/// drop over-using combinations. Ports PairOfPossiblesExhaustingTwoLines.kt (weight 125).
struct PairOfPossiblesExhaustingTwoLines: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        let digits = grid.digitSet
        var pairs: [Set<Int>] = []
        for i in 0..<digits.count { for j in 0..<digits.count where i != j { pairs.append([digits[i], digits[j]]) } }
        for dualLines in cache.adjacent(2) {
            let (cages, byId) = GridLineHelper.intersectingCagesAndPossibleCombinations(dualLines, grid, cache)
            for pair in pairs {
                let cageMin: [(cage: Cage, min: Int)] = cages.map { cage in
                    (cage, byId[cage.id]!.map { pair.intersection($0).count }.min() ?? 0)
                }
                let minOcc = cageMin.reduce(0) { $0 + $1.min }
                guard minOcc > 1 else { continue }
                for (cage, m) in cageMin where dualLines.cageContainedCompletely(cage) {
                    let occLeft = 4 - minOcc + m
                    let combos = byId[cage.id]!
                    let invalid = combos.filter { pair.intersection($0).count > occLeft }
                    guard !invalid.isEmpty else { continue }
                    let valid = Array(combos.subtracting(invalid))
                    if reduceCageToCombinations(grid, cage, valid) { return .success(changed: grid.cageCells(cage)) }
                }
            }
        }
        return .nothingChanged
    }
}
