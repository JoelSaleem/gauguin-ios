import Foundation

public enum ClassicalRating {
    /// ln(∏ cages |possibleCombinations|). Mirrors GridDifficultyCalculator.calculate().
    public static func rating(for grid: FixtureGrid) -> Double {
        guard let ds = DigitSetting(rawValue: grid.variant.digitSetting) else {
            fatalError("unknown digit setting \(grid.variant.digitSetting)")
        }
        let amount = max(grid.variant.width, grid.variant.height)
        let digits = ds.possibleDigits(amountOfNumbers: amount)
        let maxDigit = ds.maximumDigit(amountOfNumbers: amount)
        let byNumber = Dictionary(uniqueKeysWithValues: grid.cells.map { ($0.cellNumber, $0) })

        // ponytail: Double product instead of gauguin's BigInteger — within 1e-9 here, no overflow.
        var product = 1.0
        for cage in grid.cages {
            let positions = cage.cellNumbers.map { (row: byNumber[$0]!.row, column: byNumber[$0]!.column) }
            let c = CombinationCounter.count(action: cage.action, result: cage.result,
                                             cellPositions: positions, showOperators: grid.variant.showOperators,
                                             digits: digits, maximumDigit: maxDigit)
            product *= Double(c)
        }
        return Foundation.log(product) // natural log
    }
}
