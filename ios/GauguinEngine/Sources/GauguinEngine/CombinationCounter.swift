public enum CombinationCounter {
    /// Count of digit-combinations gauguin's GridSingleCageCreator enumerates for a cage.
    /// Delegates to `CageCombinations.all`; kept as a named entry point for ClassicalRating.
    public static func count(
        action: CageAction,
        result: Int,
        cellPositions: [(row: Int, column: Int)],
        showOperators: Bool,
        digits: [Int],
        maximumDigit: Int
    ) -> Int {
        CageCombinations.all(action: action, result: result, cellPositions: cellPositions,
                             showOperators: showOperators, digits: digits, maximumDigit: maximumDigit).count
    }
}
