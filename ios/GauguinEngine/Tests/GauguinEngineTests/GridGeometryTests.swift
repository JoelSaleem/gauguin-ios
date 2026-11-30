import XCTest
@testable import GauguinEngine

final class GridGeometryTests: XCTestCase {
    func testBordersAndClue() {
        let cells = [Cell(cellNumber: 0, row: 0, column: 0, value: 1, cageId: 0),
                     Cell(cellNumber: 1, row: 0, column: 1, value: 2, cageId: 0),
                     Cell(cellNumber: 2, row: 1, column: 0, value: 2, cageId: 1),
                     Cell(cellNumber: 3, row: 1, column: 1, value: 1, cageId: 1)]
        let cages = [Cage(id: 0, action: .add, result: 3, cellNumbers: [0, 1]),
                     Cage(id: 1, action: .multiply, result: 2, cellNumbers: [2, 3])]
        let v = Variant(width: 2, height: 2, showOperators: true, cageOperation: "OPERATIONS_ALL",
                        digitSetting: "FIRST_DIGIT_ONE", singleCageUsage: "FIXED_NUMBER")
        let g = PlayGrid(puzzle: Puzzle(variant: v, cells: cells, cages: cages))
        let b = GridGeometry.borders(cellNumber: 0, in: g)
        XCTAssertTrue(b.top); XCTAssertTrue(b.left)
        XCTAssertFalse(b.right)
        XCTAssertTrue(b.bottom)
        XCTAssertEqual(GridGeometry.clueAnchorCellNumber(for: cages[1]), 2)
        XCTAssertEqual(GridGeometry.clueText(for: cages[0]), "3+")
        XCTAssertEqual(GridGeometry.clueText(for: cages[1]), "2×")
    }
}
