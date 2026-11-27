public enum CageMath {
    /// Does `values` (in cage-cell order) satisfy `action` with `result`? Mirrors GridCage.kt.
    public static func isSatisfied(_ action: CageAction, values: [Int], result: Int) -> Bool {
        switch action {
        case .none: return values.count == 1 && values[0] == result
        case .singleAllPossibles: return values.count == 1 // gauguin: non-NONE single cell is always satisfied
        case .add: return values.reduce(0, +) == result
        case .multiply: return values.reduce(1, *) == result
        case .subtract:
            guard values.count == 2 else { return false }
            return abs(values[0] - values[1]) == result
        case .divide:
            // Mirrors GridCage.isDivideMathsCorrect: result 0 ⇒ exactly one zero; else larger == smaller * result.
            guard values.count == 2 else { return false }
            let a = values[0], b = values[1]
            if result == 0 { return (a == 0) != (b == 0) }
            return max(a, b) == min(a, b) * result
        }
    }

    /// The target gauguin computes for a cage given its solved cell values (GridCageResultCalculator).
    public static func result(_ action: CageAction, values: [Int]) -> Int {
        switch action {
        case .none, .singleAllPossibles: return values[0]
        case .add: return values.reduce(0, +)
        case .multiply: return values.reduce(1, *)
        case .subtract: return max(values[0], values[1]) - min(values[0], values[1])
        case .divide:
            let hi = max(values[0], values[1]), lo = min(values[0], values[1])
            return lo == 0 ? 0 : hi / lo
        }
    }
}
