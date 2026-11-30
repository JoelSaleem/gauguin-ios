/// Across two lines, if a digit must occur once in some cage, a completely-contained cage can't hold it
/// more than the remaining slots ⇒ drop those over-using combinations. Ports SinglePossibleExhaustingTwoLines.kt (75).
struct SinglePossibleExhaustingTwoLines: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        for dualLines in cache.adjacent(2) {
            let (cages, byId) = GridLineHelper.intersectingCagesAndPossibleCombinations(dualLines, grid, cache)
            for possible in grid.digitSet {
                let cageMin: [(cage: Cage, min: Int)] = cages.map { cage in
                    (cage, byId[cage.id]!.allSatisfy { $0.contains(possible) } ? 1 : 0)
                }
                let minimumOccurences = cageMin.reduce(0) { $0 + $1.min }
                guard minimumOccurences == 1 else { continue }
                for (cage, minOcc) in cageMin where dualLines.cageContainedCompletely(cage) {
                    let occurencesLeft = 2 - minimumOccurences + minOcc
                    let combos = byId[cage.id]!
                    let invalid = combos.filter { $0.filter { $0 == possible }.count > occurencesLeft }
                    guard !invalid.isEmpty else { continue }
                    let valid = Array(combos.subtracting(invalid))
                    if reduceCageToCombinations(grid, cage, valid) {
                        return .success(changed: grid.cageCells(cage))
                    }
                }
            }
        }
        return .nothingChanged
    }
}
