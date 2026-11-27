import XCTest
@testable import GauguinEngine

final class SeededRNGTests: XCTestCase {
    func testDeterministic() {
        var a = SeededRNG(seed: 42), b = SeededRNG(seed: 42)
        let sa = (0..<5).map { _ in Int.random(in: 0..<1000, using: &a) }
        let sb = (0..<5).map { _ in Int.random(in: 0..<1000, using: &b) }
        XCTAssertEqual(sa, sb)
        var c = SeededRNG(seed: 43)
        let sc = (0..<5).map { _ in Int.random(in: 0..<1000, using: &c) }
        XCTAssertNotEqual(sa, sc)
    }
}
