import XCTest
@testable import GauguinEngine

final class HumanSolverSmokeTests: XCTestCase {
    func testRatesGeneratedGrid() {
        var rng = SeededRNG(seed: 5)
        let puzzle = Generator.generateSquare(side: 4, digitSetting: .firstDigitOne,
            cageOperation: "OPERATIONS_ALL", singleCageUsage: "FIXED_NUMBER", using: &rng)
        // With only SinglePossibleInCell ported, the solver leans on the reveal fallback; the loop must
        // still terminate and produce a positive difficulty. Full-parity success comes once all 37 land.
        let result = HumanDifficulty.rate(puzzle)
        XCTAssertGreaterThan(result.difficulty, 0)
    }
}
