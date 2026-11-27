import XCTest
@testable import GauguinEngine

final class CageFormationTests: XCTestCase {
    func testEveryCellInExactlyOneValidCage() {
        var rng = SeededRNG(seed: 11)
        let side = 6
        let values = LatinSquare.generate(side: side, digits: Array(1...side), using: &rng)
        let variant = Variant(width: side, height: side, showOperators: true,
                              cageOperation: "OPERATIONS_ALL", digitSetting: "FIRST_DIGIT_ONE",
                              singleCageUsage: "FIXED_NUMBER")
        let puzzle = CageFormation.formCages(side: side, values: values, variant: variant, using: &rng)
        // Partition: each cell referenced by exactly one cage.
        let covered = puzzle.cages.flatMap(\.cellNumbers).sorted()
        XCTAssertEqual(covered, Array(0..<(side * side)))
        // Each cage's result matches its solved values.
        let byNumber = Dictionary(uniqueKeysWithValues: puzzle.cells.map { ($0.cellNumber, $0) })
        for cage in puzzle.cages {
            let vs = cage.cellNumbers.map { byNumber[$0]!.value }
            XCTAssertTrue(CageMath.isSatisfied(cage.action, values: vs, result: cage.result))
        }
    }
}
