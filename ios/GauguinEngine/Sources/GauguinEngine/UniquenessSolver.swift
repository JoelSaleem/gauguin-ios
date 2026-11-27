public enum UniquenessSolver {
    /// Number of full solutions, counted up to `limit` (so limit:2 distinguishes unique from ambiguous).
    public static func countSolutions(of puzzle: Puzzle, limit: Int = 2) -> Int {
        let side = puzzle.variant.width // square
        let digits = DigitSetting(rawValue: puzzle.variant.digitSetting)!
            .possibleDigits(amountOfNumbers: max(puzzle.variant.width, puzzle.variant.height))
        // Per cell: its cage; and whether a cage is complete so its maths can be checked.
        var cageOfCell = Array(repeating: -1, count: side * side)
        for cage in puzzle.cages { for cn in cage.cellNumbers { cageOfCell[cn] = cage.id } }
        let cageById = Dictionary(uniqueKeysWithValues: puzzle.cages.map { ($0.id, $0) })

        var assigned = Array(repeating: Int.min, count: side * side)
        var rowUsed = Array(repeating: Set<Int>(), count: side)
        var colUsed = Array(repeating: Set<Int>(), count: side)
        var count = 0

        func cageComplete(_ cageId: Int) -> Bool {
            cageById[cageId]!.cellNumbers.allSatisfy { assigned[$0] != Int.min }
        }
        func cageOK(_ cageId: Int) -> Bool {
            let cage = cageById[cageId]!
            let vs = cage.cellNumbers.map { assigned[$0] }
            return CageMath.isSatisfied(cage.action, values: vs, result: cage.result)
        }
        func solve(_ index: Int) {
            if count >= limit { return }
            if index == side * side { count += 1; return }
            let r = index / side, c = index % side
            for d in digits where !rowUsed[r].contains(d) && !colUsed[c].contains(d) {
                assigned[index] = d; rowUsed[r].insert(d); colUsed[c].insert(d)
                let cid = cageOfCell[index]
                if !cageComplete(cid) || cageOK(cid) { solve(index + 1) }
                assigned[index] = Int.min; rowUsed[r].remove(d); colUsed[c].remove(d)
                if count >= limit { return }
            }
        }
        solve(0)
        return count
    }
}
