import XCTest
@testable import GauguinEngine

final class DifficultyRatingTests: XCTestCase {
    func testBandMapping() throws {
        let rater = try DifficultyRater()
        let v = Variant(width: 3, height: 3, showOperators: true, cageOperation: "OPERATIONS_ALL",
                        digitSetting: "FIRST_DIGIT_ONE", singleCageUsage: "FIXED_NUMBER")
        XCTAssertTrue(rater.isSupported(v))
        XCTAssertEqual(rater.band(for: v, classicalRating: 1.0), .veryEasy)
        XCTAssertEqual(rater.band(for: v, classicalRating: 2.5), .medium)
        XCTAssertEqual(rater.band(for: v, classicalRating: 3.18), .hard)
        XCTAssertEqual(rater.band(for: v, classicalRating: 3.47), .extreme)
    }
}
