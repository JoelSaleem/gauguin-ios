import XCTest
@testable import GauguinEngine

final class LatinSquareTests: XCTestCase {
    func testProducesValidLatinSquare() {
        var rng = SeededRNG(seed: 7)
        for side in [4, 6, 9] {
            let values = LatinSquare.generate(side: side, digits: Array(1...side), using: &rng)
            XCTAssertEqual(values.count, side * side)
            for row in 0..<side {
                let r = (0..<side).map { values[row * side + $0] }
                XCTAssertEqual(Set(r), Set(1...side), "row \(row) side \(side)")
            }
            for col in 0..<side {
                let c = (0..<side).map { values[$0 * side + col] }
                XCTAssertEqual(Set(c), Set(1...side), "col \(col) side \(side)")
            }
        }
    }
}
