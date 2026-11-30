public enum StrategyResult { case nothingChanged; case success(changed: [SolverCell]) }

public protocol HumanStrategy { func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult }

/// Facade the strategies read (possibles cache + lines).
public final class SolverCache {
    let possiblesCache: PossiblesCache
    let linesProvider: GridLinesProvider
    init(_ grid: SolverGrid) {
        possiblesCache = PossiblesCache(grid: grid)
        linesProvider = GridLinesProvider(grid: grid)
    }
    func initialize() { possiblesCache.initialize() }
    func validateAll() { possiblesCache.validateAll() }
    func validate(_ changed: [SolverCell]) { possiblesCache.validate(changed) }
    func possibles(_ cage: Cage) -> [[Int]] { possiblesCache.possibles(cage) }
    func allLines() -> [GridLine] { linesProvider.allLines() }
    func linesWithEachPossibleValue() -> [GridLine] { linesProvider.linesWithEachPossibleValue() }
    func adjacent(_ n: Int) -> [GridLines] { linesProvider.adjacent(numberOfLines: n) }
    func adjacentWithEachPossibleValue(_ n: Int) -> [GridLines] { linesProvider.adjacentWithEachPossibleValue(numberOfLines: n) }
}
