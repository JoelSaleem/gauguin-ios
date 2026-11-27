public enum SolutionValidator {
    /// Returns a human-readable description of the first invariant violated, or nil if the solution is valid.
    public static func firstViolation(in puzzle: Puzzle) -> String? {
        let byNumber = Dictionary(uniqueKeysWithValues: puzzle.cells.map { ($0.cellNumber, $0) })

        // 1. Latin-rectangle: every row and column is distinct; the longer dimension's lines
        //    hold the full digit set (gauguin's eachRow/ColumnContainsEachPossibleValue).
        let digitSet = Set(puzzle.cells.map(\.value))
        let longestSide = max(puzzle.variant.width, puzzle.variant.height)
        let rowsMustBeFull = puzzle.variant.width == longestSide
        let colsMustBeFull = puzzle.variant.height == longestSide
        for row in 0..<puzzle.variant.height {
            let values = puzzle.cells.filter { $0.row == row }.map(\.value)
            if Set(values).count != values.count { return "row \(row) has a duplicate digit" }
            if rowsMustBeFull && Set(values) != digitSet { return "row \(row) digit set mismatch" }
        }
        for col in 0..<puzzle.variant.width {
            let values = puzzle.cells.filter { $0.column == col }.map(\.value)
            if Set(values).count != values.count { return "column \(col) has a duplicate digit" }
            if colsMustBeFull && Set(values) != digitSet { return "column \(col) digit set mismatch" }
        }

        // 2. Cage maths (shared CageMath, mirrors GridCage.kt).
        for cage in puzzle.cages {
            let values = cage.cellNumbers.compactMap { byNumber[$0]?.value }
            if values.count != cage.cellNumbers.count { return "cage \(cage.id) references a missing cell" }
            if !CageMath.isSatisfied(cage.action, values: values, result: cage.result) {
                return "cage \(cage.id) maths fail: \(cage.action) \(values) != \(cage.result)"
            }
        }
        return nil
    }
}
