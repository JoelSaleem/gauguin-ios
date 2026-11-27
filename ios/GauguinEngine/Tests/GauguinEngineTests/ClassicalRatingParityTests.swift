import XCTest
@testable import GauguinEngine

final class ClassicalRatingParityTests: XCTestCase {
    func testClassicalRatingMatchesOracle() throws {
        let fixtures = try Fixtures.all(in: Bundle.module)
        XCTAssertGreaterThanOrEqual(fixtures.count, 30, "run `./gradlew :fixtures:run` first")
        for (i, grid) in fixtures.enumerated() {
            let swiftRating = ClassicalRating.rating(for: grid)
            XCTAssertEqual(swiftRating, grid.classicalRating, accuracy: 1e-9,
                           "fixture #\(i) (\(grid.variant.digitSetting), \(grid.variant.width)x\(grid.variant.height))")
        }
    }
}
