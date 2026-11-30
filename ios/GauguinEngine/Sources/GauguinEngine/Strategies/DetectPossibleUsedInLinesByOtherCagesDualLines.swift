/// If two cages each force a shared digit within two adjacent lines, that digit can't be elsewhere in the lines ⇒
/// remove it from the lines' other cells. Ports DetectPossibleUsedInLinesByOtherCagesDualLines.kt (weight 98).
struct DetectPossibleUsedInLinesByOtherCagesDualLines: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        for dualLines in cache.adjacent(2) {
            let (cages, byId) = GridLineHelper.intersectingCagesAndPossibles(dualLines, grid, cache)
            for firstCage in cages {
                let pf = byId[firstCage.id]!
                let inEachFirst = grid.digitSet.filter { p in pf.allSatisfy { $0.contains(p) } }
                guard !inEachFirst.isEmpty else { continue }
                for other in cages where other.id > firstCage.id {
                    let po = byId[other.id]!
                    let inEachOther = Set(grid.digitSet.filter { p in po.allSatisfy { $0.contains(p) } })
                    let both = inEachFirst.filter { inEachOther.contains($0) }
                    guard !both.isEmpty else { continue }
                    let firstNums = Set(grid.cageCells(firstCage).map { $0.cellNumber })
                    let otherNums = Set(grid.cageCells(other).map { $0.cellNumber })
                    let foreign = dualLines.cells().filter { !firstNums.contains($0.cellNumber) && !otherNums.contains($0.cellNumber) }
                    var found = false
                    for p in both where foreign.contains(where: { $0.possibles.contains(p) }) {
                        found = true
                        for c in foreign { c.possibles.remove(p) }
                    }
                    if found { return .success(changed: foreign) }
                }
            }
        }
        return .nothingChanged
    }
}
