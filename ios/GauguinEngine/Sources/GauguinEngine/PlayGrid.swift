import Foundation

public struct PlayCell: Codable, Sendable, Equatable {
    public let cellNumber, row, column, value, cageId: Int
    public var userValue: Int?
    public var marks: Set<Int> = []
    init(_ c: Cell) { cellNumber = c.cellNumber; row = c.row; column = c.column; value = c.value; cageId = c.cageId }
}

public struct PlayGrid: Codable, Sendable {
    public let variant: Variant
    public let cages: [Cage]
    public private(set) var cells: [PlayCell]
    public var selected: Int?
    public var elapsed: TimeInterval = 0
    private var undoStack: [UndoRecord] = []

    private struct UndoRecord: Codable, Sendable { let cell: Int; let value: Int?; let marks: Set<Int> }

    public init(puzzle: Puzzle) {
        variant = puzzle.variant
        cages = puzzle.cages
        cells = puzzle.cells.map(PlayCell.init)
    }

    public mutating func select(_ cellNumber: Int) { selected = cellNumber }

    public mutating func enter(_ digit: Int) {
        guard let i = selectedIndex else { return }
        pushUndo(i)
        cells[i].userValue = digit
        cells[i].marks = []
    }

    public mutating func toggleMark(_ digit: Int) {
        guard let i = selectedIndex, cells[i].userValue == nil else { return }
        pushUndo(i)
        if cells[i].marks.contains(digit) { cells[i].marks.remove(digit) } else { cells[i].marks.insert(digit) }
    }

    public mutating func clearSelected() {
        guard let i = selectedIndex else { return }
        pushUndo(i)
        cells[i].userValue = nil
        cells[i].marks = []
    }

    public mutating func undo() {
        guard let r = undoStack.popLast() else { return }
        if let j = cells.firstIndex(where: { $0.cellNumber == r.cell }) {
            cells[j].userValue = r.value
            cells[j].marks = r.marks
        }
    }

    public var isSolved: Bool { cells.allSatisfy { $0.userValue == $0.value } }

    /// Cells whose userValue duplicates another in the same row or column (for highlight).
    public func duplicateCellNumbers() -> Set<Int> {
        var dups = Set<Int>()
        for a in cells where a.userValue != nil {
            for b in cells where b.cellNumber != a.cellNumber && b.userValue == a.userValue
                && (b.row == a.row || b.column == a.column) {
                dups.insert(a.cellNumber); dups.insert(b.cellNumber)
            }
        }
        return dups
    }

    private var selectedIndex: Int? { selected.flatMap { s in cells.firstIndex { $0.cellNumber == s } } }
    private mutating func pushUndo(_ i: Int) {
        undoStack.append(UndoRecord(cell: cells[i].cellNumber, value: cells[i].userValue, marks: cells[i].marks))
    }
}
