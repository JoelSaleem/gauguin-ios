import XCTest
@testable import GauguinEngine

final class PlayGridTests: XCTestCase {
    private func play() -> PlayGrid {
        let cells = [Cell(cellNumber: 0, row: 0, column: 0, value: 1, cageId: 0),
                     Cell(cellNumber: 1, row: 0, column: 1, value: 2, cageId: 0),
                     Cell(cellNumber: 2, row: 1, column: 0, value: 2, cageId: 1),
                     Cell(cellNumber: 3, row: 1, column: 1, value: 1, cageId: 1)]
        let cages = [Cage(id: 0, action: .add, result: 3, cellNumbers: [0, 1]),
                     Cage(id: 1, action: .add, result: 3, cellNumbers: [2, 3])]
        let v = Variant(width: 2, height: 2, showOperators: true, cageOperation: "OPERATIONS_ALL",
                        digitSetting: "FIRST_DIGIT_ONE", singleCageUsage: "FIXED_NUMBER")
        return PlayGrid(puzzle: Puzzle(variant: v, cells: cells, cages: cages))
    }

    func testEnterValueClearsMarksAndUndo() {
        var g = play()
        g.select(0); g.toggleMark(2); XCTAssertEqual(g.cells[0].marks, [2])
        g.enter(1)
        XCTAssertEqual(g.cells[0].userValue, 1)
        XCTAssertTrue(g.cells[0].marks.isEmpty)
        g.undo(); XCTAssertNil(g.cells[0].userValue); XCTAssertEqual(g.cells[0].marks, [2])
        g.undo(); XCTAssertTrue(g.cells[0].marks.isEmpty)
    }

    func testDuplicatesAndSolved() {
        var g = play()
        g.select(0); g.enter(2); g.select(1); g.enter(2)
        XCTAssertTrue(g.duplicateCellNumbers().contains(0))
        XCTAssertTrue(g.duplicateCellNumbers().contains(1))
        XCTAssertFalse(g.isSolved)
        for (n, v) in [(0, 1), (1, 2), (2, 2), (3, 1)] { g.select(n); g.enter(v) }
        XCTAssertTrue(g.isSolved)
    }

    func testCodableRoundTrip() throws {
        var g = play(); g.select(0); g.enter(1); g.elapsed = 42
        let data = try JSONEncoder().encode(g)
        let restored = try JSONDecoder().decode(PlayGrid.self, from: data)
        XCTAssertEqual(restored.cells[0].userValue, 1)
        XCTAssertEqual(restored.elapsed, 42)
    }
}
