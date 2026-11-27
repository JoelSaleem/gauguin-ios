public enum SolutionValidator {
    /// Returns a human-readable description of the first invariant violated, or nil if the solution is valid.
    public static func firstViolation(in grid: FixtureGrid) -> String? {
        let byNumber = Dictionary(uniqueKeysWithValues: grid.cells.map { ($0.cellNumber, $0) })

        // 1. Latin-rectangle: every row and column is distinct; the longer dimension's lines
        //    hold the full digit set (gauguin's eachRow/ColumnContainsEachPossibleValue).
        let digitSet = Set(grid.cells.map(\.value))
        let longestSide = max(grid.variant.width, grid.variant.height)
        let rowsMustBeFull = grid.variant.width == longestSide
        let colsMustBeFull = grid.variant.height == longestSide
        for row in 0..<grid.variant.height {
            let values = grid.cells.filter { $0.row == row }.map(\.value)
            if Set(values).count != values.count { return "row \(row) has a duplicate digit" }
            if rowsMustBeFull && Set(values) != digitSet { return "row \(row) digit set mismatch" }
        }
        for col in 0..<grid.variant.width {
            let values = grid.cells.filter { $0.column == col }.map(\.value)
            if Set(values).count != values.count { return "column \(col) has a duplicate digit" }
            if colsMustBeFull && Set(values) != digitSet { return "column \(col) digit set mismatch" }
        }

        // 2. Cage maths (mirrors GridCage.kt).
        for cage in grid.cages {
            let values = cage.cellNumbers.compactMap { byNumber[$0]?.value }
            if values.count != cage.cellNumbers.count { return "cage \(cage.id) references a missing cell" }
            if !cageSatisfied(cage.action, values: values, result: cage.result) {
                return "cage \(cage.id) maths fail: \(cage.action) \(values) != \(cage.result)"
            }
        }
        return nil
    }

    private static func cageSatisfied(_ action: CageAction, values: [Int], result: Int) -> Bool {
        switch action {
        case .none, .singleAllPossibles:
            return values.count == 1 && values[0] == result
        case .add:
            return values.reduce(0, +) == result
        case .multiply:
            return values.reduce(1, *) == result
        case .subtract:
            guard values.count == 2 else { return false }
            return abs(values[0] - values[1]) == result
        case .divide:
            // Mirrors GridCage.isDivideMathsCorrect: result 0 ⇒ exactly one value is 0; else larger == smaller * result.
            guard values.count == 2 else { return false }
            let a = values[0], b = values[1]
            if result == 0 { return (a == 0) != (b == 0) }
            return max(a, b) == min(a, b) * result
        }
    }
}
