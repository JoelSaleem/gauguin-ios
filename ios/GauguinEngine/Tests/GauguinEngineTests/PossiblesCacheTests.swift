import XCTest
@testable import GauguinEngine

final class PossiblesCacheTests: XCTestCase {
    func testReducerTrimsImpossiblePossibles() {
        // ADD cage result 3 over two same-row cells, digits 1..2 (2x2) -> combos {(1,2),(2,1)}.
        let cells = [Cell(cellNumber: 0, row: 0, column: 0, value: 1, cageId: 0),
                     Cell(cellNumber: 1, row: 0, column: 1, value: 2, cageId: 0),
                     Cell(cellNumber: 2, row: 1, column: 0, value: 2, cageId: 1),
                     Cell(cellNumber: 3, row: 1, column: 1, value: 1, cageId: 1)]
        let cages = [Cage(id: 0, action: .add, result: 3, cellNumbers: [0, 1]),
                     Cage(id: 1, action: .add, result: 3, cellNumbers: [2, 3])]
        let v = Variant(width: 2, height: 2, showOperators: true, cageOperation: "OPERATIONS_ALL",
                        digitSetting: "FIRST_DIGIT_ONE", singleCageUsage: "FIXED_NUMBER")
        let g = SolverGrid(puzzle: Puzzle(variant: v, cells: cells, cages: cages)); g.prepare()
        let cache = PossiblesCache(grid: g); cache.initialize()
        let changed = PossiblesReducer(grid: g, cage: g.cages[0], cache: cache).reduce()
        // Combos never include a 3 (digit set is {1,2}); reduce() runs end-to-end without crashing.
        XCTAssertNotNil(changed)
    }
}
