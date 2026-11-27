public enum CombinationCounter {
    /// Count of digit-combinations gauguin's GridSingleCageCreator enumerates for a cage.
    /// `cellPositions` are the cage's cells in cage order.
    public static func count(
        action: CageAction,
        result: Int,
        cellPositions: [(row: Int, column: Int)],
        showOperators: Bool,
        digits: [Int],
        maximumDigit: Int
    ) -> Int {
        let n = cellPositions.count
        let digitSet = Set(digits)
        let nonZero = digits.filter { $0 != 0 }
        let constraint = positionConstraint(cellPositions)

        if !showOperators {
            return noOperatorCount(result: result, n: n, digits: digits, nonZero: nonZero,
                                   maximumDigit: maximumDigit, digitSet: digitSet, constraint: constraint)
        }
        switch action {
        case .none: return 1
        case .singleAllPossibles: return digits.count
        case .subtract: return subtractCount(result: result, digits: digits)
        case .divide: return divideCount(result: result, digits: digits, digitSet: digitSet)
        case .add: return addAssignments(target: result, n: n, digits: digits, constraint: constraint).count
        case .multiply: return multiplyAssignments(target: result, n: n, digits: digits,
                                                    nonZero: nonZero, constraint: constraint).count
        }
    }

    // MARK: Positional constraint (mirrors GridCageType.satisfiesConstraints)

    private static func positionConstraint(_ pos: [(row: Int, column: Int)]) -> ([Int]) -> Bool {
        var pairs: [(Int, Int)] = []
        for i in 0..<pos.count {
            for j in (i + 1)..<pos.count where pos[i].row == pos[j].row || pos[i].column == pos[j].column {
                pairs.append((i, j))
            }
        }
        return { a in pairs.allSatisfy { a[$0.0] != a[$0.1] } }
    }

    // MARK: Operator-mode enumerators (mirror creation/cage/operation/*)

    private static func addAssignments(target: Int, n: Int, digits: [Int], constraint: ([Int]) -> Bool) -> [[Int]] {
        var cur = Array(repeating: 0, count: n)
        var out: [[Int]] = []
        func go(_ cells: Int, _ remaining: Int) {
            if cells == 1 {
                if digits.contains(remaining) { cur[0] = remaining; if constraint(cur) { out.append(cur) } }
                return
            }
            for d in digits { cur[cells - 1] = d; go(cells - 1, remaining - d) }
        }
        go(n, target)
        return out
    }

    private static func multiplyAssignments(target: Int, n: Int, digits: [Int], nonZero: [Int],
                                            constraint: ([Int]) -> Bool) -> [[Int]] {
        target == 0
            ? multiplyZeroAssignments(n: n, digits: digits, constraint: constraint)
            : multiplyNonZeroAssignments(target: target, n: n, nonZero: nonZero, constraint: constraint)
    }

    private static func multiplyNonZeroAssignments(target: Int, n: Int, nonZero: [Int],
                                                   constraint: ([Int]) -> Bool) -> [[Int]] {
        var cur = Array(repeating: 0, count: n)
        var out: [[Int]] = []
        func go(_ cells: Int, _ remaining: Int) {
            if cells == 1 {
                if nonZero.contains(remaining) { cur[0] = remaining; if constraint(cur) { out.append(cur) } }
                return
            }
            for d in nonZero where remaining % d == 0 { cur[cells - 1] = d; go(cells - 1, remaining / d) }
        }
        go(n, target)
        return out
    }

    private static func multiplyZeroAssignments(n: Int, digits: [Int], constraint: ([Int]) -> Bool) -> [[Int]] {
        var cur = Array(repeating: 0, count: n)
        var out: [[Int]] = []
        func go(_ cells: Int, _ zeroPresent: Bool) {
            if cells == 1 && !zeroPresent {
                cur[0] = 0; if constraint(cur) { out.append(cur) }; return
            }
            for d in digits {
                cur[cells - 1] = d
                if cells == 1 {
                    if constraint(cur) { out.append(cur) }
                } else if d == 0 {
                    go(cells - 1, true)
                } else {
                    go(cells - 1, zeroPresent)
                }
            }
        }
        go(n, false)
        return out
    }

    private static func subtractCount(result: Int, digits: [Int]) -> Int {
        var count = 0
        for a in digits { for b in digits where abs(a - b) == result { count += 1 } }
        return count
    }

    private static func divideCount(result: Int, digits: [Int], digitSet: Set<Int>) -> Int {
        var count = 0
        for digit in digits where result == 0 || digit % result == 0 {
            let other = result == 0 ? 0 : digit / result
            if digit != other && digitSet.contains(other) { count += 2 } // adds (a,b) and (b,a)
        }
        return count
    }

    // MARK: No-operator mode (mirrors possibleCombinationsNoOperator)

    private static func noOperatorCount(result: Int, n: Int, digits: [Int], nonZero: [Int],
                                        maximumDigit: Int, digitSet: Set<Int>, constraint: ([Int]) -> Bool) -> Int {
        if n == 1 { return 1 }
        if n == 2 { return noOperatorTwoCellCount(result: result, digits: digits,
                                                  maximumDigit: maximumDigit, digitSet: digitSet) }
        // n >= 3: add-combos UNION mult-combos, deduped by content.
        var union = Set(addAssignments(target: result, n: n, digits: digits, constraint: constraint))
        for m in multiplyAssignments(target: result, n: n, digits: digits, nonZero: nonZero, constraint: constraint) {
            union.insert(m)
        }
        return union.count
    }

    private static func noOperatorTwoCellCount(result: Int, digits: [Int],
                                               maximumDigit: Int, digitSet: Set<Int>) -> Int {
        var count = 0
        for i1 in digits where i1 + 1 <= maximumDigit {
            for i2 in (i1 + 1)...maximumDigit where digitSet.contains(i2) &&
                (i2 - i1 == result || i1 - i2 == result || result * i1 == i2 ||
                 result * i2 == i1 || i1 + i2 == result || i1 * i2 == result) {
                count += 2 // adds (i1,i2) and (i2,i1)
            }
        }
        return count
    }
}
