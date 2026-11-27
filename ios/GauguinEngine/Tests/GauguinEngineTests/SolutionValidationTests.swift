import XCTest
@testable import GauguinEngine

final class SolutionValidationTests: XCTestCase {
    func testHandBuiltSolvedGridValidates() throws {
        // 2x2: rows/cols are permutations of {1,2}; both cages ADD to 3.
        let grid = FixtureGrid(
            variant: Variant(width: 2, height: 2, showOperators: true,
                             cageOperation: "OPERATIONS_ALL", digitSetting: "FIRST_DIGIT_ONE",
                             singleCageUsage: "FIXED_NUMBER"),
            cells: [
                Cell(cellNumber: 0, row: 0, column: 0, value: 1, cageId: 0),
                Cell(cellNumber: 1, row: 0, column: 1, value: 2, cageId: 0),
                Cell(cellNumber: 2, row: 1, column: 0, value: 2, cageId: 1),
                Cell(cellNumber: 3, row: 1, column: 1, value: 1, cageId: 1),
            ],
            cages: [
                Cage(id: 0, action: .add, result: 3, cellNumbers: [0, 1]),
                Cage(id: 1, action: .add, result: 3, cellNumbers: [2, 3]),
            ],
            classicalRating: 1.0
        )
        XCTAssertNil(SolutionValidator.firstViolation(in: grid.puzzle))
    }

    func testEveryOracleFixtureHasValidSolution() throws {
        let fixtures = try Fixtures.all(in: Bundle.module)
        XCTAssertGreaterThanOrEqual(fixtures.count, 30, "run `./gradlew :fixtures:run` first")
        for (i, grid) in fixtures.enumerated() {
            XCTAssertNil(SolutionValidator.firstViolation(in: grid.puzzle), "fixture #\(i) invalid")
        }
    }
}
