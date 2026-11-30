public final class SolverCell {
    public let cellNumber: Int, row: Int, column: Int, value: Int, cageId: Int
    public var userValue: Int?
    public var possibles: Set<Int> = []
    init(_ c: Cell) { cellNumber = c.cellNumber; row = c.row; column = c.column; value = c.value; cageId = c.cageId }
    public var isUserValueSet: Bool { userValue != nil }
    public var isUserValueCorrect: Bool { userValue == value }
}

public final class SolverGrid {
    public let variant: Variant
    public let cells: [SolverCell]
    public let cages: [Cage]
    private let byNumber: [Int: SolverCell]
    private let cageById: [Int: Cage]
    private let digits: [Int]

    public init(puzzle: Puzzle) {
        variant = puzzle.variant
        cells = puzzle.cells.map(SolverCell.init)
        cages = puzzle.cages
        byNumber = Dictionary(uniqueKeysWithValues: cells.map { ($0.cellNumber, $0) })
        cageById = Dictionary(uniqueKeysWithValues: puzzle.cages.map { ($0.id, $0) })
        digits = DigitSetting(rawValue: puzzle.variant.digitSetting)!
            .possibleDigits(amountOfNumbers: max(puzzle.variant.width, puzzle.variant.height))
    }

    public func cell(_ number: Int) -> SolverCell { byNumber[number]! }
    public func cellAt(_ row: Int, _ column: Int) -> SolverCell { byNumber[row * variant.width + column]! }
    public func cage(id: Int) -> Cage { cageById[id]! }
    public func cageOf(_ c: SolverCell) -> Cage { cageById[c.cageId]! }
    public func cageCells(_ cage: Cage) -> [SolverCell] { cage.cellNumbers.map { byNumber[$0]! } }
    public var digitSet: [Int] { digits }

    /// possibles = full digit set, userValue nil (mirrors prepareGrid / addPossiblesAtNewGame).
    public func prepare() { for c in cells { c.possibles = Set(digits); c.userValue = nil } }

    public func isSolved() -> Bool { !cells.contains { !$0.isUserValueCorrect } }

    public func cellsAtSameRow(_ c: SolverCell) -> [SolverCell] { cells.filter { $0.row == c.row && $0 !== c } }
    public func cellsAtSameColumn(_ c: SolverCell) -> [SolverCell] { cells.filter { $0.column == c.column && $0 !== c } }

    /// Mirrors Grid.setUserValueAndRemovePossibles + removePossiblesFromCellValue.
    @discardableResult
    public func setUserValueAndRemovePossibles(_ cell: SolverCell, _ value: Int) -> [SolverCell] {
        cell.userValue = value
        cell.possibles = []
        var changed: [SolverCell] = [cell]
        for other in cells where (other.row == cell.row || other.column == cell.column) && other.possibles.contains(value) {
            other.possibles.remove(value)
            changed.append(other)
        }
        return changed
    }

    /// A deep copy carrying the current solving state (userValue / possibles) — for trial solving (Nishio).
    func copyForTrial() -> SolverGrid {
        let snapshot = cells.map {
            Cell(cellNumber: $0.cellNumber, row: $0.row, column: $0.column, value: $0.value, cageId: $0.cageId)
        }
        let copy = SolverGrid(puzzle: Puzzle(variant: variant, cells: snapshot, cages: cages))
        for c in cells {
            let tc = copy.cell(c.cellNumber)
            if let uv = c.userValue { tc.userValue = uv; tc.possibles = [] } else { tc.possibles = c.possibles }
        }
        return copy
    }

    /// Mirrors GridCage.isUserMathCorrect: an incomplete cage is OK; a full one must satisfy its maths.
    func isUserMathCorrect(_ cage: Cage) -> Bool {
        let cc = cageCells(cage)
        if cc.contains(where: { !$0.isUserValueSet }) { return true }
        if cc.count == 1 { return cage.action == .none ? (cc[0].userValue == cc[0].value) : true }
        let values = cc.map { $0.userValue! }
        if variant.showOperators { return CageMath.isSatisfied(cage.action, values: values, result: cage.result) }
        return CageMath.isSatisfied(.add, values: values, result: cage.result)
            || CageMath.isSatisfied(.multiply, values: values, result: cage.result)
            || CageMath.isSatisfied(.subtract, values: values, result: cage.result)
            || CageMath.isSatisfied(.divide, values: values, result: cage.result)
    }
}
