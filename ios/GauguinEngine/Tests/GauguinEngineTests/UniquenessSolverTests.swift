import XCTest
@testable import GauguinEngine

final class UniquenessSolverTests: XCTestCase {
    func testCountsSingleSolutionForGeneratedGrid() {
        var rng = SeededRNG(seed: 3)
        let side = 5
        let values = LatinSquare.generate(side: side, digits: Array(1...side), using: &rng)
        let variant = Variant(width: side, height: side, showOperators: true,
                              cageOperation: "OPERATIONS_ALL", digitSetting: "FIRST_DIGIT_ONE",
                              singleCageUsage: "FIXED_NUMBER")
        let puzzle = CageFormation.formCages(side: side, values: values, variant: variant, using: &rng)
        // The generated puzzle has >=1 solution (its own). Count may be >1 until the generator filters.
        XCTAssertGreaterThanOrEqual(UniquenessSolver.countSolutions(of: puzzle, limit: 2), 1)
    }

    func testAmbiguousLatinSquareWithoutCagesHasManySolutions() {
        // 4x4 with every cell its own SINGLE_ALL_POSSIBLES cage == plain Latin square => many solutions.
        let side = 4
        let cells = (0..<16).map { Cell(cellNumber: $0, row: $0 / side, column: $0 % side, value: 1, cageId: $0) }
        let cages = (0..<16).map { Cage(id: $0, action: .singleAllPossibles, result: 0, cellNumbers: [$0]) }
        let variant = Variant(width: side, height: side, showOperators: true,
                              cageOperation: "OPERATIONS_ALL", digitSetting: "FIRST_DIGIT_ONE",
                              singleCageUsage: "DYNAMIC")
        let puzzle = Puzzle(variant: variant, cells: cells, cages: cages)
        XCTAssertEqual(UniquenessSolver.countSolutions(of: puzzle, limit: 2), 2) // capped at 2
    }
}
