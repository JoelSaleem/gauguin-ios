import XCTest
@testable import GauguinEngine

final class GeneratorPropertyTests: XCTestCase {
    func testGeneratesValidUniqueGridsAcrossVariants() throws {
        let settings: [DigitSetting] = [.firstDigitOne, .primeNumbers, .firstDigitMinusFive]
        let ops = ["OPERATIONS_ALL", "OPERATIONS_ADD_SUB", "OPERATIONS_MULT"]
        var seed: UInt64 = 1
        for side in [4, 5, 6] {
            for ds in settings {
                for op in ops {
                    var rng = SeededRNG(seed: seed); seed += 1
                    let puzzle = Generator.generateSquare(side: side, digitSetting: ds,
                                                          cageOperation: op, singleCageUsage: "FIXED_NUMBER",
                                                          using: &rng)
                    XCTAssertNil(SolutionValidator.firstViolation(in: puzzle), "\(side) \(ds) \(op)")
                    XCTAssertEqual(UniquenessSolver.countSolutions(of: puzzle, limit: 2), 1, "not unique: \(side) \(ds) \(op)")
                    let digits = ds.possibleDigits(amountOfNumbers: side)
                    XCTAssertEqual(Set(puzzle.cells.map(\.value)), Set(digits), "digit set \(side) \(ds)")
                }
            }
        }
    }
}
