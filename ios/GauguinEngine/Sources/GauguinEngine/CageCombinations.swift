public enum CageCombinations {
    /// All digit-combinations gauguin's GridSingleCageCreator enumerates for a cage (in cage order).
    public static func all(action: CageAction, result: Int, cellPositions: [(row: Int, column: Int)],
                           showOperators: Bool, digits: [Int], maximumDigit: Int) -> [[Int]] {
        let n = cellPositions.count
        let digitSet = Set(digits)
        let nonZero = digits.filter { $0 != 0 }
        let constraint = positionConstraint(cellPositions)
        if !showOperators {
            return noOperator(result: result, n: n, digits: digits, nonZero: nonZero,
                              maximumDigit: maximumDigit, digitSet: digitSet, constraint: constraint)
        }
        switch action {
        case .none: return [[result]]
        case .singleAllPossibles: return digits.map { [$0] }
        case .subtract: return subtract(result: result, digits: digits)
        case .divide: return divide(result: result, digits: digits, digitSet: digitSet)
        case .add: return add(target: result, n: n, digits: digits, constraint: constraint)
        case .multiply: return multiply(target: result, n: n, digits: digits, nonZero: nonZero, constraint: constraint)
        }
    }

    // MARK: Positional constraint (mirrors GridCageType.satisfiesConstraints)

    static func positionConstraint(_ pos: [(row: Int, column: Int)]) -> ([Int]) -> Bool {
        var pairs: [(Int, Int)] = []
        for i in 0..<pos.count {
            for j in (i + 1)..<pos.count where pos[i].row == pos[j].row || pos[i].column == pos[j].column {
                pairs.append((i, j))
            }
        }
        return { a in pairs.allSatisfy { a[$0.0] != a[$0.1] } }
    }

    // MARK: Operator-mode enumerators (mirror creation/cage/operation/*)

    static func add(target: Int, n: Int, digits: [Int], constraint: ([Int]) -> Bool) -> [[Int]] {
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

    static func multiply(target: Int, n: Int, digits: [Int], nonZero: [Int], constraint: ([Int]) -> Bool) -> [[Int]] {
        target == 0
            ? multiplyZero(n: n, digits: digits, constraint: constraint)
            : multiplyNonZero(target: target, n: n, nonZero: nonZero, constraint: constraint)
    }

    static func multiplyNonZero(target: Int, n: Int, nonZero: [Int], constraint: ([Int]) -> Bool) -> [[Int]] {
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

    static func multiplyZero(n: Int, digits: [Int], constraint: ([Int]) -> Bool) -> [[Int]] {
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

    static func subtract(result: Int, digits: [Int]) -> [[Int]] {
        var out: [[Int]] = []
        for a in digits { for b in digits where abs(a - b) == result { out.append([a, b]) } }
        return out
    }

    static func divide(result: Int, digits: [Int], digitSet: Set<Int>) -> [[Int]] {
        var out: [[Int]] = []
        for d in digits where result == 0 || d % result == 0 {
            let other = result == 0 ? 0 : d / result
            if d != other && digitSet.contains(other) { out.append([d, other]); out.append([other, d]) }
        }
        return out
    }

    // MARK: No-operator mode (mirrors possibleCombinationsNoOperator)

    static func noOperator(result: Int, n: Int, digits: [Int], nonZero: [Int],
                           maximumDigit: Int, digitSet: Set<Int>, constraint: ([Int]) -> Bool) -> [[Int]] {
        if n == 1 { return [[result]] }
        if n == 2 { return noOperatorTwoCell(result: result, digits: digits, maximumDigit: maximumDigit, digitSet: digitSet) }
        // n >= 3: add-combos UNION mult-combos, deduped by content.
        var union = Set(add(target: result, n: n, digits: digits, constraint: constraint))
        for m in multiply(target: result, n: n, digits: digits, nonZero: nonZero, constraint: constraint) {
            union.insert(m)
        }
        return Array(union)
    }

    static func noOperatorTwoCell(result: Int, digits: [Int], maximumDigit: Int, digitSet: Set<Int>) -> [[Int]] {
        var out: [[Int]] = []
        for i1 in digits where i1 + 1 <= maximumDigit {
            for i2 in (i1 + 1)...maximumDigit where digitSet.contains(i2) &&
                (i2 - i1 == result || i1 - i2 == result || result * i1 == i2 ||
                 result * i2 == i1 || i1 + i2 == result || i1 * i2 == result) {
                out.append([i1, i2]); out.append([i2, i1])
            }
        }
        return out
    }
}
