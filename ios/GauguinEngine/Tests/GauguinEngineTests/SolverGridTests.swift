import XCTest
@testable import GauguinEngine

final class SolverGridTests: XCTestCase {
    private func grid() -> SolverGrid {
        // 2x2, two horizontal ADD cages; solution rows/cols are {1,2}.
        let cells = [Cell(cellNumber: 0, row: 0, column: 0, value: 1, cageId: 0),
                     Cell(cellNumber: 1, row: 0, column: 1, value: 2, cageId: 0),
                     Cell(cellNumber: 2, row: 1, column: 0, value: 2, cageId: 1),
                     Cell(cellNumber: 3, row: 1, column: 1, value: 1, cageId: 1)]
        let cages = [Cage(id: 0, action: .add, result: 3, cellNumbers: [0, 1]),
                     Cage(id: 1, action: .add, result: 3, cellNumbers: [2, 3])]
        let v = Variant(width: 2, height: 2, showOperators: true, cageOperation: "OPERATIONS_ALL",
                        digitSetting: "FIRST_DIGIT_ONE", singleCageUsage: "FIXED_NUMBER")
        return SolverGrid(puzzle: Puzzle(variant: v, cells: cells, cages: cages))
    }

    func testPrepareAndSetValueRemovesPossibles() {
        let g = grid()
        g.prepare() // possibles = {1,2}
        XCTAssertEqual(g.cell(0).possibles, [1, 2])
        let changed = g.setUserValueAndRemovePossibles(g.cell(0), 1)
        XCTAssertEqual(g.cell(0).userValue, 1)
        XCTAssertTrue(g.cell(0).possibles.isEmpty)
        XCTAssertFalse(g.cell(1).possibles.contains(1)) // same row
        XCTAssertFalse(g.cell(2).possibles.contains(1)) // same column
        XCTAssertTrue(g.cell(3).possibles.contains(1))  // neither row nor column
        XCTAssertTrue(changed.contains { $0.cellNumber == 0 })
        XCTAssertTrue(changed.contains { $0.cellNumber == 1 })
    }

    func testIsSolved() {
        let g = grid(); g.prepare()
        for n in 0..<4 { _ = g.setUserValueAndRemovePossibles(g.cell(n), g.cell(n).value) }
        XCTAssertTrue(g.isSolved())
    }
}
