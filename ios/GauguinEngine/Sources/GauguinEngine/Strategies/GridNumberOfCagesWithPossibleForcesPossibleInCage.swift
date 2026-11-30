/// Per digit: count how many occurrences remain across the grid; if the cages with a static count of that digit
/// already account for them, strip it from the dynamic cages (or force the exact count when one dynamic cage remains).
/// Ports GridNumberOfCagesWithPossibleForcesPossibleInCage.kt (weight 89).
struct GridNumberOfCagesWithPossibleForcesPossibleInCage: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        let smallestSide = min(grid.variant.width, grid.variant.height)
        for possible in grid.digitSet {
            let numberLeft = smallestSide - grid.cells.filter { $0.userValue == possible }.count
            let cagesWithPossible = grid.cages.filter { cage in
                let cc = grid.cageCells(cage)
                return cc.contains { !$0.isUserValueSet } && cc.contains { $0.possibles.contains(possible) }
            }
            guard !cagesWithPossible.isEmpty else { continue }

            func unsetCount(_ cage: Cage, _ combo: [Int]) -> Int {
                let cc = grid.cageCells(cage)
                return combo.indices.filter { !cc[$0].isUserValueSet && combo[$0] == possible }.count
            }
            let staticCages = cagesWithPossible.filter { cage in
                let combos = cache.possibles(cage)
                let first = unsetCount(cage, combos.first!)
                return combos.allSatisfy { unsetCount(cage, $0) == first }
            }
            let staticNumber = staticCages.reduce(0) { $0 + unsetCount($1, cache.possibles($1).first!) }
            let staticIds = Set(staticCages.map { $0.id })
            let dynamicCages = cagesWithPossible.filter { !staticIds.contains($0.id) }

            if staticNumber == numberLeft {
                for dyn in dynamicCages {
                    let keep = cache.possibles(dyn).filter { unsetCount(dyn, $0) == 0 }
                    if reduceCageToCombinations(grid, dyn, keep) { return .success(changed: grid.cageCells(dyn)) }
                }
            } else if dynamicCages.count == 1 {
                let dyn = dynamicCages[0]
                let missing = numberLeft - staticNumber
                let keep = cache.possibles(dyn).filter { unsetCount(dyn, $0) == missing }
                if reduceCageToCombinations(grid, dyn, keep) { return .success(changed: grid.cageCells(dyn)) }
            }
        }
        return .nothingChanged
    }
}
