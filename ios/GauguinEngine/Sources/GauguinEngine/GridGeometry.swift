public enum GridGeometry {
    public struct Edges: Equatable { public var top, left, bottom, right: Bool }

    /// Which sides of a cell are cage boundaries (neighbor is a different cage, or the grid edge).
    public static func borders(cellNumber: Int, in grid: PlayGrid) -> Edges {
        let w = grid.variant.width, h = grid.variant.height
        let cell = grid.cells.first { $0.cellNumber == cellNumber }!
        func cage(_ r: Int, _ c: Int) -> Int? {
            guard r >= 0, c >= 0, r < h, c < w else { return nil }
            return grid.cells.first { $0.row == r && $0.column == c }!.cageId
        }
        let me = cell.cageId
        return Edges(top: cage(cell.row - 1, cell.column) != me,
                     left: cage(cell.row, cell.column - 1) != me,
                     bottom: cage(cell.row + 1, cell.column) != me,
                     right: cage(cell.row, cell.column + 1) != me)
    }

    /// The top-left cell of a cage (lowest cellNumber) — where the clue is drawn.
    public static func clueAnchorCellNumber(for cage: Cage) -> Int { cage.cellNumbers.min()! }

    public static func clueText(for cage: Cage) -> String {
        let symbol: String
        switch cage.action {
        case .add: symbol = "+"
        case .subtract: symbol = "−"
        case .multiply: symbol = "×"
        case .divide: symbol = "÷"
        case .none, .singleAllPossibles: symbol = ""
        }
        return "\(cage.result)\(symbol)"
    }
}
