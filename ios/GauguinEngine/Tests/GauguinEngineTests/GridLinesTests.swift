import XCTest
@testable import GauguinEngine

final class GridLinesTests: XCTestCase {
    func testLinesAndAdjacent() {
        let side = 4
        let cells = (0..<16).map { Cell(cellNumber: $0, row: $0 / side, column: $0 % side,
                                        value: ($0 % side) + 1, cageId: $0) }
        let cages = (0..<16).map { Cage(id: $0, action: .none, result: ($0 % side) + 1, cellNumbers: [$0]) }
        let v = Variant(width: side, height: side, showOperators: true, cageOperation: "OPERATIONS_ALL",
                        digitSetting: "FIRST_DIGIT_ONE", singleCageUsage: "FIXED_NUMBER")
        let g = SolverGrid(puzzle: Puzzle(variant: v, cells: cells, cages: cages))
        let provider = GridLinesProvider(grid: g)
        XCTAssertEqual(provider.linesWithEachPossibleValue().count, 8) // 4 rows + 4 cols (square)
        XCTAssertEqual(provider.adjacent(numberOfLines: 2).count, 6)   // 3 col-pairs + 3 row-pairs
    }
}
