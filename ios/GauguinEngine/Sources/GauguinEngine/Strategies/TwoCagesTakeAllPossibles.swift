/// If two completely-contained cages must together use a digit 3× across the lines, no other cell in the lines
/// can hold it. Ports AbstractTwoCagesTakeAllPossibles.kt (TwoLines weight 78, ThreeLines weight 79).
private func twoCagesTakeAllPossibles(_ grid: SolverGrid, _ cache: SolverCache, numberOfLines: Int) -> StrategyResult {
    for lines in cache.adjacent(numberOfLines) {
        let contained = lines.cagesContainedCompletly()
        for cageOne in contained {
            for cageTwo in contained where cageTwo.id != cageOne.id {
                let p1 = cache.possibles(cageOne)
                let p2 = cache.possibles(cageTwo)
                for possible in grid.digitSet {
                    guard p1.allSatisfy({ $0.contains(possible) }), p2.allSatisfy({ $0.contains(possible) }) else { continue }
                    let minOcc = (p1.map { $0.filter { $0 == possible }.count }.min() ?? 0)
                        + (p2.map { $0.filter { $0 == possible }.count }.min() ?? 0)
                    guard minOcc == 3 else { continue }
                    let targets = lines.cells().filter {
                        $0.possibles.contains(possible) && grid.cageOf($0).id != cageOne.id && grid.cageOf($0).id != cageTwo.id
                    }
                    if !targets.isEmpty {
                        for t in targets { t.possibles.remove(possible) }
                        return .success(changed: targets)
                    }
                }
            }
        }
    }
    return .nothingChanged
}

struct TwoCagesTakeAllPossiblesTwoLines: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        twoCagesTakeAllPossibles(grid, cache, numberOfLines: 2)
    }
}

struct TwoCagesTakeAllPossiblesThreeLines: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        twoCagesTakeAllPossibles(grid, cache, numberOfLines: 3)
    }
}
