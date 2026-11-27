import XCTest
@testable import GauguinEngine

final class CombinationCounterTests: XCTestCase {
    private let sameRowTwoCells = [(row: 0, column: 0), (row: 0, column: 1)]

    func testAddTwoCellsDistinct() {
        // digits 1..3, target 3, cells share a row -> {(1,2),(2,1)} = 2.
        let n = CombinationCounter.count(action: .add, result: 3, cellPositions: sameRowTwoCells,
                                         showOperators: true, digits: [1, 2, 3], maximumDigit: 3)
        XCTAssertEqual(n, 2)
    }

    func testSubtractTwoCells() {
        // |a-b| == 1 over 1..3 -> (1,2),(2,1),(2,3),(3,2) = 4.
        let n = CombinationCounter.count(action: .subtract, result: 1, cellPositions: sameRowTwoCells,
                                         showOperators: true, digits: [1, 2, 3], maximumDigit: 3)
        XCTAssertEqual(n, 4)
    }

    func testSingleAndNone() {
        let single = CombinationCounter.count(action: .singleAllPossibles, result: 0,
                                              cellPositions: [(0, 0)], showOperators: true,
                                              digits: [1, 2, 3, 4], maximumDigit: 4)
        XCTAssertEqual(single, 4)
        let none = CombinationCounter.count(action: .none, result: 2, cellPositions: [(0, 0)],
                                            showOperators: true, digits: [1, 2, 3, 4], maximumDigit: 4)
        XCTAssertEqual(none, 1)
    }
}
