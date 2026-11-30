/// A cage's in-line sum must fit between the min/max the other cages can take, so the lines total holds ⇒
/// drop out-of-range combinations. Ports AbstractMinMaxSum.kt (OneLine 89, TwoLines 130, ThreeLines 210).
func minMaxSum(_ grid: SolverGrid, _ cache: SolverCache, numberOfLines: Int) -> StrategyResult {
    let fullSum = grid.digitSet.reduce(0, +) * numberOfLines
    for lines in cache.adjacentWithEachPossibleValue(numberOfLines) {
        let cages = lines.cageObjects()
        for cage in cages {
            var minSum = 0, maxSum = 0
            for other in cages where other.id != cage.id {
                let sums = lines.allPossiblesInLines(other, cache).map { $0.reduce(0, +) }
                minSum += sums.min() ?? 0
                maxSum += sums.max() ?? 0
            }
            let projected = lines.allPossiblesInLines(cage, cache)
            let within = projected.filter { $0.reduce(0, +) + minSum <= fullSum && $0.reduce(0, +) + maxSum >= fullSum }
            guard within.count < projected.count else { continue }
            let valid = cache.possibles(cage).filter { combo in within.contains { $0 == lines.possiblesInLines(cage, combo) } }
            if reduceCageToCombinations(grid, cage, valid) { return .success(changed: grid.cageCells(cage)) }
        }
    }
    return .nothingChanged
}

struct MinMaxSumOneLine: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult { minMaxSum(grid, cache, numberOfLines: 1) }
}
struct MinMaxSumTwoLines: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult { minMaxSum(grid, cache, numberOfLines: 2) }
}
struct MinMaxSumThreeLines: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult { minMaxSum(grid, cache, numberOfLines: 3) }
}
