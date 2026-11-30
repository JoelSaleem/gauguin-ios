/// If all cages but one have fixed sum-parity, the last cage's parity is forced by the grid total ⇒ drop wrong-parity combos.
/// Ports OddEvenCheckGridSum.kt (weight 200).
struct OddEvenCheckGridSum: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        var dynamic: Cage?
        var remainingEven = EvenOddSumUtils.mod2(grid.digitSet.reduce(0, +) * min(grid.variant.width, grid.variant.height)) == 0
        for cage in grid.cages {
            if EvenOddSumUtils.hasOnlyEvenOrOddSums(grid, cage, cache) {
                let even = EvenOddSumUtils.hasEvenSumsOnly(grid, cage, cache)
                remainingEven = (remainingEven == even)
            } else if dynamic == nil {
                dynamic = cage
            } else {
                return .nothingChanged
            }
        }
        guard let cage = dynamic else { return .nothingChanged }
        let want = remainingEven ? 0 : 1
        let combos = cache.possibles(cage)
        let withNeeded = combos.filter { EvenOddSumUtils.mod2($0.reduce(0, +)) == want }
        if withNeeded.count < combos.count, reduceCageToCombinations(grid, cage, withNeeded) {
            return .success(changed: grid.cageCells(cage))
        }
        return .nothingChanged
    }
}
