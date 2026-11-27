enum LatinSquare {
    /// Backtracking Latin square; `values[row*side + col]`. Ports GridRandomizer (square ⇒ fill order irrelevant).
    static func generate(side: Int, digits: [Int], using rng: inout SeededRNG) -> [Int] {
        var values = Array(repeating: Int.min, count: side * side)
        func used(_ v: Int, row: Int, col: Int) -> Bool {
            for i in 0..<side where values[row * side + i] == v { return true }
            for i in 0..<side where values[i * side + col] == v { return true }
            return false
        }
        func fill(_ index: Int) -> Bool {
            if index == side * side { return true }
            let row = index / side, col = index % side
            for d in digits.shuffled(using: &rng) where !used(d, row: row, col: col) {
                values[index] = d
                if fill(index + 1) { return true }
                values[index] = Int.min
            }
            return false
        }
        _ = fill(0)
        return values
    }
}
