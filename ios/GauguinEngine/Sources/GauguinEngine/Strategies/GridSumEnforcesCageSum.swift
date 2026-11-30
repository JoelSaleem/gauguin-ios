/// If all cages but one have a static sum, the last cage's sum is forced by the grid total ⇒ drop wrong-sum combos.
/// Ports GridSumEnforcesCageSum.kt (weight 160).
struct GridSumEnforcesCageSum: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        var dynamic: Cage?
        var staticGridSum = 0
        for cage in grid.cages {
            if StaticSumUtils.hasStaticSum(grid, cage, cache) {
                staticGridSum += StaticSumUtils.staticSum(grid, cage, cache)
            } else if dynamic == nil {
                dynamic = cage
            } else {
                return .nothingChanged
            }
        }
        guard let cage = dynamic else { return .nothingChanged }
        let needed = grid.digitSet.reduce(0, +) * min(grid.variant.width, grid.variant.height) - staticGridSum
        let combos = cache.possibles(cage)
        let withNeeded = combos.filter { $0.reduce(0, +) == needed }
        if withNeeded.count < combos.count, reduceCageToCombinations(grid, cage, withNeeded) {
            return .success(changed: grid.cageCells(cage))
        }
        return .nothingChanged
    }
}
