/// If every cage in the line(s) but one has a fixed sum-parity, the last cage's in-line sum parity is forced ⇒
/// drop combos of the wrong parity. Ports AbstractLinesOddEvenCheckSum.kt (Single 90, Dual 110, Triple 150).
func linesOddEvenCheckSum(_ grid: SolverGrid, _ cache: SolverCache, numberOfLines: Int) -> StrategyResult {
    for lines in cache.adjacentWithEachPossibleValue(numberOfLines) {
        var single: Cage?
        var remainingEven = EvenOddSumUtils.mod2(grid.digitSet.reduce(0, +) * numberOfLines) == 0
        var ambiguous = false
        for cage in lines.cageObjects() {
            if EvenOddSumUtils.hasOnlyEvenOrOddSumsInCells(grid, cage, lines, cache) {
                let even = EvenOddSumUtils.hasEvenSumsOnlyInCells(grid, cage, lines, cache)
                remainingEven = (remainingEven == even) // !(remainingEven xor even)
            } else if single == nil {
                single = cage
            } else {
                ambiguous = true; break
            }
        }
        guard !ambiguous, let cage = single else { continue }
        let combos = cache.possibles(cage)
        let want = remainingEven ? 0 : 1
        let withNeeded = combos.filter { EvenOddSumUtils.mod2(lines.possiblesInLines(cage, $0).reduce(0, +)) == want }
        if !withNeeded.isEmpty, withNeeded.count < combos.count, reduceCageToCombinations(grid, cage, withNeeded) {
            return .success(changed: grid.cageCells(cage))
        }
    }
    return .nothingChanged
}

struct OddEvenCheckSumSingle: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult { linesOddEvenCheckSum(grid, cache, numberOfLines: 1) }
}
struct OddEvenCheckSumDual: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult { linesOddEvenCheckSum(grid, cache, numberOfLines: 2) }
}
struct OddEvenCheckSumTriple: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult { linesOddEvenCheckSum(grid, cache, numberOfLines: 3) }
}
