/// If exactly one cage in the line(s) has a non-static sum, its in-line sum is forced ⇒ drop combos that miss it.
/// Ports AbstractLinesSingleCagePossiblesSum.kt (Single 80, Dual 100, Triple 140).
func linesSingleCagePossiblesSum(_ grid: SolverGrid, _ cache: SolverCache, numberOfLines: Int) -> StrategyResult {
    let fullSum = grid.digitSet.reduce(0, +) * numberOfLines
    for lines in cache.adjacentWithEachPossibleValue(numberOfLines) {
        var single: Cage?
        var staticGridSum = 0
        var ambiguous = false
        for cage in lines.cageObjects() {
            let hasOne = grid.cageCells(cage).filter { lines.contains($0) }.contains { !$0.isUserValueSet }
            if !StaticSumUtils.hasStaticSumInLines(grid, cage, lines, cache) {
                if single != nil, hasOne { ambiguous = true; break }
                single = cage
            } else {
                staticGridSum += StaticSumUtils.staticSumInLines(grid, cage, lines, cache)
            }
        }
        guard !ambiguous, let cage = single else { continue }
        let needed = fullSum - staticGridSum
        let combos = cache.possibles(cage)
        let withNeeded = combos.filter { lines.possiblesInLines(cage, $0).reduce(0, +) == needed }
        if !withNeeded.isEmpty, withNeeded.count < combos.count, reduceCageToCombinations(grid, cage, withNeeded) {
            return .success(changed: grid.cageCells(cage))
        }
    }
    return .nothingChanged
}

struct LineSingleCagePossiblesSumSingle: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        linesSingleCagePossiblesSum(grid, cache, numberOfLines: 1)
    }
}
struct LinesSingleCagePossiblesSumDual: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        linesSingleCagePossiblesSum(grid, cache, numberOfLines: 2)
    }
}
struct LinesSingleCagePossiblesSumTriple: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        linesSingleCagePossiblesSum(grid, cache, numberOfLines: 3)
    }
}
