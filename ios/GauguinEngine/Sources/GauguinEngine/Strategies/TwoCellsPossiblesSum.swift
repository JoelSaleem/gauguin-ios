/// When exactly two cells across the line(s) carry the dynamic sum, their values must total the remaining sum ⇒
/// drop any possible in one cell whose complement is absent in the other. Ports AbstractTwoCellsPossiblesSum.kt (85/86/87).
func twoCellsPossiblesSum(_ grid: SolverGrid, _ cache: SolverCache, numberOfLines: Int) -> StrategyResult {
    let fullSum = grid.digitSet.reduce(0, +) * numberOfLines
    for lines in cache.adjacentWithEachPossibleValue(numberOfLines) {
        var cellsNotCovered: [SolverCell] = []
        var staticGridSum = 0
        var aborted = false
        for cage in lines.cageObjects() {
            let cageCells = grid.cageCells(cage)
            if !StaticSumUtils.hasStaticSumInLines(grid, cage, lines, cache) {
                cellsNotCovered += cageCells.filter { lines.contains($0) && !$0.isUserValueSet }
                staticGridSum += cageCells.filter { lines.contains($0) && $0.isUserValueSet }.compactMap { $0.userValue }.reduce(0, +)
                if cellsNotCovered.count > 2 { aborted = true; break }
            } else {
                staticGridSum += StaticSumUtils.staticSumInLines(grid, cage, lines, cache)
            }
        }
        guard !aborted, cellsNotCovered.count == 2 else { continue }
        let needed = fullSum - staticGridSum
        var found = false
        for cell in cellsNotCovered {
            let other = cellsNotCovered.first { $0 !== cell }!
            for possible in cell.possibles.sorted() where !other.possibles.contains(needed - possible) {
                found = true
                cell.possibles.remove(possible)
            }
        }
        if found { return .success(changed: cellsNotCovered) }
    }
    return .nothingChanged
}

struct TwoCellsPossiblesSumSingleLine: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult { twoCellsPossiblesSum(grid, cache, numberOfLines: 1) }
}
struct TwoCellsPossiblesSumTwoLines: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult { twoCellsPossiblesSum(grid, cache, numberOfLines: 2) }
}
struct TwoCellsPossiblesSumThreeLines: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult { twoCellsPossiblesSum(grid, cache, numberOfLines: 3) }
}
