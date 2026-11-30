/// Registry: RemoveImpossibleCombinationInLineBecauseOfSingleCell (weight 25). Ports RemoveImpossibleCombinationInLine.kt.
/// Removes a possible whose only cage-combination forces line values that are impossible given other cells/cages.
struct RemoveImpossibleCombinationInLine: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        for line in cache.allLines() {
            for cage in lineCages(line, grid) {
                let validPossibles = cache.possibles(cage)
                let cageCells = grid.cageCells(cage)
                let lineCageCells = cageCells.filter { line.contains($0) && !$0.isUserValueSet }
                let lineCageCellIndexes = lineCageCells.map { lc in cageCells.firstIndex { $0 === lc }! }
                for cell in lineCageCells {
                    let cellIndex = cageCells.firstIndex { $0 === cell }!
                    let valuesAtIndex = validPossibles.map { $0[cellIndex] }
                    let singleCombo = orderedDistinct(valuesAtIndex).filter { v in valuesAtIndex.filter { $0 == v }.count == 1 }
                    for scp in singleCombo where cell.possibles.contains(scp) {
                        guard let combo = validPossibles.first(where: { $0[cellIndex] == scp }) else { continue }
                        let singlePossible = lineCageCellIndexes.map { combo[$0] }
                        if !singlePossible.isEmpty,
                           isImpossible(line: line, cage: cage, cache: cache, grid: grid, singlePossible: Set(singlePossible)) {
                            cell.possibles.remove(scp)
                            return .success(changed: [cell])
                        }
                    }
                }
            }
        }
        return .nothingChanged
    }

    private func isImpossible(line: GridLine, cage: Cage, cache: SolverCache, grid: SolverGrid, singlePossible: Set<Int>) -> Bool {
        // ...because another (single) cell in the line has all its possibles inside singlePossible.
        for other in line.cells() where grid.cageOf(other).id != cage.id && !other.isUserValueSet {
            if singlePossible.isSuperset(of: other.possibles) { return true }
        }
        // ...because every combination of another cage in the line uses a singlePossible value at its line cells.
        for otherCage in lineCages(line, grid) where otherCage.id != cage.id {
            let otherCombos = cache.possibles(otherCage)
            let otherCells = grid.cageCells(otherCage)
            let otherLineIdx = otherCells.enumerated()
                .filter { line.contains($0.element) && !$0.element.isUserValueSet }
                .map { $0.offset }
            if otherCombos.allSatisfy({ combo in !Set(otherLineIdx.map { combo[$0] }).isDisjoint(with: singlePossible) }) {
                return true
            }
        }
        return false
    }

    /// Unique cages touching the line, in first-appearance (cell) order.
    private func lineCages(_ line: GridLine, _ grid: SolverGrid) -> [Cage] {
        var seen = Set<Int>()
        var result: [Cage] = []
        for cell in line.cells() {
            let cage = grid.cageOf(cell)
            if seen.insert(cage.id).inserted { result.append(cage) }
        }
        return result
    }

    private func orderedDistinct(_ values: [Int]) -> [Int] {
        var seen = Set<Int>()
        return values.filter { seen.insert($0).inserted }
    }
}
