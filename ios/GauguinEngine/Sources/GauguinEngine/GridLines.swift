public enum LineType { case row, column }

extension SolverCell: Hashable {
    public static func == (a: SolverCell, b: SolverCell) -> Bool { a === b }
    public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
}

public final class GridLine: Hashable {
    let grid: SolverGrid, type: LineType, index: Int
    init(_ grid: SolverGrid, _ type: LineType, _ index: Int) { self.grid = grid; self.type = type; self.index = index }
    public func contains(_ c: SolverCell) -> Bool { type == .row ? c.row == index : c.column == index }
    public func cells() -> [SolverCell] { grid.cells.filter { contains($0) } }
    public func cages() -> Set<Int> { Set(cells().map { grid.cageOf($0).id }) }
    /// Unique cages touching the line, in first-appearance (cell) order.
    public func cageObjects() -> [Cage] {
        var seen = Set<Int>()
        var result: [Cage] = []
        for c in cells() {
            let cage = grid.cageOf(c)
            if seen.insert(cage.id).inserted { result.append(cage) }
        }
        return result
    }
    public static func == (a: GridLine, b: GridLine) -> Bool { a.type == b.type && a.index == b.index }
    public func hash(into h: inout Hasher) { h.combine(type); h.combine(index) }
}

public final class GridLines {
    public let lines: [GridLine]
    private let grid: SolverGrid
    private let orderedCells: [SolverCell]
    private let cellSet: Set<SolverCell>

    init(_ grid: SolverGrid, _ lines: [GridLine]) {
        self.grid = grid
        self.lines = lines
        var seen = Set<SolverCell>()
        var ordered: [SolverCell] = []
        for l in lines { for c in l.cells() where seen.insert(c).inserted { ordered.append(c) } }
        orderedCells = ordered
        cellSet = seen
    }

    public func cells() -> [SolverCell] { orderedCells }
    public func contains(_ c: SolverCell) -> Bool { cellSet.contains(c) }

    /// Unique cages touching these lines, in cell order.
    public func cageObjects() -> [Cage] {
        var seen = Set<Int>()
        var result: [Cage] = []
        for c in orderedCells {
            let cage = grid.cageOf(c)
            if seen.insert(cage.id).inserted { result.append(cage) }
        }
        return result
    }

    public func cageCellsInLines(_ cage: Cage) -> [SolverCell] { grid.cageCells(cage).filter { cellSet.contains($0) } }
    public func cageContainedCompletely(_ cage: Cage) -> Bool { grid.cageCells(cage).allSatisfy { cellSet.contains($0) } }
    public func cagesContainedCompletly() -> [Cage] { cageObjects().filter { cageContainedCompletely($0) } }

    /// The combo's values at the cage cells that lie within these lines.
    public func possiblesInLines(_ cage: Cage, _ combo: [Int]) -> [Int] {
        let cc = grid.cageCells(cage)
        return cc.indices.filter { cellSet.contains(cc[$0]) }.map { combo[$0] }
    }

    public func allPossiblesInLines(_ cage: Cage, _ cache: SolverCache) -> [[Int]] {
        cache.possibles(cage).map { possiblesInLines(cage, $0) }
    }
}

public final class GridLinesProvider {
    private let grid: SolverGrid
    public init(grid: SolverGrid) { self.grid = grid }

    public func allLines() -> [GridLine] {
        (0..<grid.variant.width).map { GridLine(grid, .column, $0) } +
        (0..<grid.variant.height).map { GridLine(grid, .row, $0) }
    }
    /// Lines that contain every possible value: gauguin's rule — columns if height is the longer side,
    /// rows if width is (both for a square).
    public func linesWithEachPossibleValue() -> [GridLine] {
        let longest = max(grid.variant.width, grid.variant.height)
        var out: [GridLine] = []
        if grid.variant.height == longest { out += (0..<grid.variant.width).map { GridLine(grid, .column, $0) } }
        if grid.variant.width == longest { out += (0..<grid.variant.height).map { GridLine(grid, .row, $0) } }
        return out
    }

    public func adjacentWithEachPossibleValue(numberOfLines n: Int) -> [GridLines] {
        let longest = max(grid.variant.width, grid.variant.height)
        var out: [GridLines] = []
        if grid.variant.height == longest {
            for c in 0..<max(0, grid.variant.width - n + 1) {
                out.append(GridLines(grid, (c..<c + n).map { GridLine(grid, .column, $0) }))
            }
        }
        if grid.variant.width == longest {
            for r in 0..<max(0, grid.variant.height - n + 1) {
                out.append(GridLines(grid, (r..<r + n).map { GridLine(grid, .row, $0) }))
            }
        }
        return out
    }
    public func adjacent(numberOfLines n: Int) -> [GridLines] {
        var out: [GridLines] = []
        for c in 0...(grid.variant.width - n) { out.append(GridLines(grid, (c..<c + n).map { GridLine(grid, .column, $0) })) }
        for r in 0...(grid.variant.height - n) { out.append(GridLines(grid, (r..<r + n).map { GridLine(grid, .row, $0) })) }
        return out
    }
}
