import XCTest
@testable import GauguinEngine

final class GenerateInBandTests: XCTestCase {
    func testGeneratesIntoRequestedBandWhenSupported() throws {
        let rater = try DifficultyRater()
        var rng = SeededRNG(seed: 99)
        let target: DifficultySetting = .easy
        let puzzle = Generator.generateInBand(side: 5, digitSetting: .firstDigitOne,
            cageOperation: "OPERATIONS_ALL", singleCageUsage: "FIXED_NUMBER",
            bands: [target], rater: rater, using: &rng)
        XCTAssertNil(SolutionValidator.firstViolation(in: puzzle))
        XCTAssertEqual(UniquenessSolver.countSolutions(of: puzzle, limit: 2), 1)
        let rating = ClassicalRating.rating(for: puzzle.asFixture())
        if let band = rater.band(for: puzzle.variant, classicalRating: rating) {
            XCTAssertEqual(band, target)
        } // if unsupported, any grid is accepted — no assertion
    }
}
