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
    init(_ grid: SolverGrid, _ lines: [GridLine]) { self.grid = grid; self.lines = lines }
    public func cells() -> Set<SolverCell> { Set(lines.flatMap { $0.cells() }) }
    public func cageCellsInLines(_ cage: Cage) -> [SolverCell] { grid.cageCells(cage).filter { cells().contains($0) } }
    public func cageContainedCompletely(_ cage: Cage) -> Bool { grid.cageCells(cage).allSatisfy { cells().contains($0) } }
}

public final class GridLinesProvider {
    private let grid: SolverGrid
    public init(grid: SolverGrid) { self.grid = grid }
    private var square: Bool { grid.variant.width == grid.variant.height } // square ⇒ every line is full

    public func allLines() -> [GridLine] {
        (0..<grid.variant.width).map { GridLine(grid, .column, $0) } +
        (0..<grid.variant.height).map { GridLine(grid, .row, $0) }
    }
    public func linesWithEachPossibleValue() -> [GridLine] { square ? allLines() : [] } // Plan 3b: rectangular refinement
    public func adjacent(numberOfLines n: Int) -> [GridLines] {
        var out: [GridLines] = []
        for c in 0...(grid.variant.width - n) { out.append(GridLines(grid, (c..<c + n).map { GridLine(grid, .column, $0) })) }
        for r in 0...(grid.variant.height - n) { out.append(GridLines(grid, (r..<r + n).map { GridLine(grid, .row, $0) })) }
        return out
    }
}
