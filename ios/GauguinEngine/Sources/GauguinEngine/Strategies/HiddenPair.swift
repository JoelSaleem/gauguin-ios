/// A 2-possible cell plus a cage (in the same line) whose every combination holds one of the pair ⇒
/// remove the pair from the line's other cells. Ports HiddenPair.kt (weight 70).
struct HiddenPair: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        for line in cache.adjacent(1) {
            for cell in line.cells() where !cell.isUserValueSet && cell.possibles.count == 2 {
                let pair = cell.possibles
                let values = pair.sorted()
                let a = values[0], b = values[1]
                for cage in line.cageObjects() where cage.id != grid.cageOf(cell).id {
                    let combos = line.allPossiblesInLines(cage, cache)
                    guard combos.allSatisfy({ $0.contains(a) || $0.contains(b) }) else { continue }
                    let targets = line.cells().filter {
                        $0 !== cell && grid.cageOf($0).id != cage.id && ($0.possibles.contains(a) || $0.possibles.contains(b))
                    }
                    if !targets.isEmpty {
                        for t in targets { t.possibles.subtract(pair) }
                        return .success(changed: targets)
                    }
                }
            }
        }
        return .nothingChanged
    }
}
