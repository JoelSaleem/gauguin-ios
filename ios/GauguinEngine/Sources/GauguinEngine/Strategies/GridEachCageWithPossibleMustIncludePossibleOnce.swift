/// If a digit must occur N more times and exactly N cages can hold it (none twice), each must hold it once ⇒
/// drop combos without it. Ports GridEachCageWithPossibleMustIncludePossibleOnce.kt (weight 99).
struct GridEachCageWithPossibleMustIncludePossibleOnce: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        let smallestSide = min(grid.variant.width, grid.variant.height)
        for possible in grid.digitSet {
            let left = smallestSide - grid.cells.filter { $0.userValue == possible }.count
            let cagesWith = grid.cages.filter { grid.cageCells($0).contains { $0.possibles.contains(possible) } }
            guard cagesWith.count == left else { continue }
            let noDouble = cagesWith.allSatisfy { cage in
                cache.possibles(cage).allSatisfy { $0.filter { $0 == possible }.count <= 1 }
            }
            guard noDouble else { continue }
            var reducedCells: [SolverCell] = []
            for cage in cagesWith {
                let keep = cache.possibles(cage).filter { $0.filter { $0 == possible }.count == 1 }
                if reduceCageToCombinations(grid, cage, keep) { reducedCells += grid.cageCells(cage) }
            }
            if !reducedCells.isEmpty { return .success(changed: reducedCells) }
        }
        return .nothingChanged
    }
}
