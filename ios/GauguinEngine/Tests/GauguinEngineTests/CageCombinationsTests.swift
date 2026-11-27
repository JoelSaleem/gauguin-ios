import XCTest
@testable import GauguinEngine

final class CageCombinationsTests: XCTestCase {
    func testAddTwoCellsSameRow() {
        let combos = CageCombinations.all(action: .add, result: 3,
            cellPositions: [(0, 0), (0, 1)], showOperators: true, digits: [1, 2, 3], maximumDigit: 3)
        XCTAssertEqual(Set(combos.map { $0 }), [[2, 1], [1, 2]])
    }
    func testCountDelegationMatches() {
        // CombinationCounter must still agree with .all(...).count.
        let n = CombinationCounter.count(action: .multiply, result: 6, cellPositions: [(0, 0), (0, 1)],
            showOperators: true, digits: [1, 2, 3], maximumDigit: 3)
        let m = CageCombinations.all(action: .multiply, result: 6, cellPositions: [(0, 0), (0, 1)],
            showOperators: true, digits: [1, 2, 3], maximumDigit: 3).count
        XCTAssertEqual(n, m)
    }
}
