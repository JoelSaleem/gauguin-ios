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

enum CageFormation {
    static func formCages(side: Int, values: [Int], variant: Variant, using rng: inout SeededRNG) -> Puzzle {
        let digits = DigitSetting(rawValue: variant.digitSetting)!.possibleDigits(amountOfNumbers: side)
        // Retry loop (mirrors createCages' do/while restart).
        while true {
            if let puzzle = attempt(side: side, values: values, variant: variant, digits: digits, using: &rng) {
                return puzzle
            }
        }
    }

    private static func cell(_ r: Int, _ c: Int, side: Int) -> Int? {
        (r < 0 || c < 0 || r >= side || c >= side) ? nil : r * side + c
    }

    private static func attempt(side: Int, values: [Int], variant: Variant,
                                digits: [Int], using rng: inout SeededRNG) -> Puzzle? {
        var cageOf = Array(repeating: -1, count: side * side)
        var cages: [Cage] = []
        var cageId = 0
        let usage = variant.singleCageUsage

        // FIXED_NUMBER: place floor(sqrt(area)/2) singles at distinct row/col/value.
        if usage == "FIXED_NUMBER" {
            let singles = Int(Double(side * side).squareRoot() / 2)
            var rowUsed = Array(repeating: false, count: side)
            var colUsed = Array(repeating: false, count: side)
            var valUsed = Set<Int>()
            var placed = 0
            var guardCount = 0
            while placed < singles && guardCount < 100 * side * side {
                guardCount += 1
                let idx = Int.random(in: 0..<(side * side), using: &rng)
                let r = idx / side, c = idx % side, v = values[idx]
                if rowUsed[r] || colUsed[c] || valUsed.contains(v) || cageOf[idx] != -1 { continue }
                rowUsed[r] = true; colUsed[c] = true; valUsed.insert(v)
                cageOf[idx] = cageId
                cages.append(Cage(id: cageId, action: .none, result: v, cellNumbers: [idx]))
                cageId += 1; placed += 1
            }
        }

        for idx in 0..<(side * side) where cageOf[idx] == -1 {
            let r = idx / side, c = idx % side
            guard let shape = pickShape(r: r, c: c, side: side, cageOf: cageOf, using: &rng) else {
                if usage == "DYNAMIC" {
                    cageOf[idx] = cageId
                    cages.append(Cage(id: cageId, action: .none, result: values[idx], cellNumbers: [idx]))
                    cageId += 1
                    continue
                }
                return nil // clear all + restart
            }
            let members = shape.offsets.map { cell(r + $0.dRow, c + $0.dCol, side: side)! }
            let memberValues = members.map { values[$0] }
            let action = OperationDecider.decide(cellCount: members.count, values: memberValues,
                                                 operationSet: variant.cageOperation, using: &rng)
            let result = CageMath.result(action, values: memberValues)
            for m in members { cageOf[m] = cageId }
            cages.append(Cage(id: cageId, action: action, result: result, cellNumbers: members))
            cageId += 1
        }

        let cells = (0..<(side * side)).map {
            Cell(cellNumber: $0, row: $0 / side, column: $0 % side, value: values[$0], cageId: cageOf[$0])
        }
        return Puzzle(variant: variant, cells: cells, cages: cages)
    }

    /// Random classic shape whose offset cells are all in-bounds and uncaged (mirrors calculateCageType).
    private static func pickShape(r: Int, c: Int, side: Int, cageOf: [Int],
                                  using rng: inout SeededRNG) -> CageShape? {
        var candidates = CageShapes.classic.shuffled(using: &rng)
        while let shape = candidates.popLast() {
            let fits = shape.offsets.allSatisfy { off in
                guard let cc = cell(r + off.dRow, c + off.dCol, side: side) else { return false }
                return cageOf[cc] == -1
            }
            if fits { return shape }
        }
        return nil
    }
}

enum OperationDecider {
    static func decide(cellCount: Int, values: [Int], operationSet: String, using rng: inout SeededRNG) -> CageAction {
        if cellCount == 1 { return .none }
        if operationSet == "OPERATIONS_MULT" { return .multiply }
        let addSub: Bool
        switch operationSet {
        case "OPERATIONS_ADD_SUB": addSub = true
        case "OPERATIONS_ADD_MULT": addSub = Bool.random(using: &rng) // overridden by forced guards below
        default: addSub = Double.random(in: 0..<1, using: &rng) < 0.5
        }
        if addSub || operationSet == "OPERATIONS_ADD_SUB" {
            if cellCount > 2 || operationSet == "OPERATIONS_ADD_MULT" { return .add }
            return Double.random(in: 0..<1, using: &rng) >= 0.25 ? .subtract : .add
        } else {
            if cellCount > 2 || operationSet == "OPERATIONS_ADD_MULT" { return .multiply }
            let canDivide = canHandleDivide(values)
            return (Double.random(in: 0..<1, using: &rng) >= 0.25 && canDivide) ? .divide : .multiply
        }
    }

    private static func canHandleDivide(_ values: [Int]) -> Bool {
        let hi = max(values[0], values[1]), lo = min(values[0], values[1])
        if lo == 0 && hi == 0 { return false }
        if lo == 0 || hi == 0 { return true }
        return hi % lo == 0
    }
}

public enum Generator {
    /// Generate-until-unique (ports RandomCageGridCalculator's retry loop).
    public static func generateSquare(side: Int, digitSetting: DigitSetting, cageOperation: String,
                                      singleCageUsage: String, using rng: inout SeededRNG) -> Puzzle {
        let digits = digitSetting.possibleDigits(amountOfNumbers: side)
        let variant = Variant(width: side, height: side, showOperators: true,
                              cageOperation: cageOperation, digitSetting: digitSetting.rawValue,
                              singleCageUsage: singleCageUsage)
        while true {
            let values = LatinSquare.generate(side: side, digits: digits, using: &rng)
            let puzzle = CageFormation.formCages(side: side, values: values, variant: variant, using: &rng)
            if UniquenessSolver.countSolutions(of: puzzle, limit: 2) == 1 { return puzzle }
        }
    }
}

public extension Puzzle {
    /// Wrap as a FixtureGrid (rating fields unused here) so ClassicalRating helpers apply.
    func asFixture() -> FixtureGrid {
        FixtureGrid(variant: variant, cells: cells, cages: cages, classicalRating: 0)
    }
}

public extension Generator {
    /// Generate until the grid's band is in `bands`. Accepts any grid when the variant is unsupported
    /// or `bands` covers all settings (mirrors DifficultyAwareGridCreator.isWantedDifficulty).
    static func generateInBand(side: Int, digitSetting: DigitSetting, cageOperation: String,
                               singleCageUsage: String, bands: Set<DifficultySetting>,
                               rater: DifficultyRater, using rng: inout SeededRNG) -> Puzzle {
        let acceptAny = bands.count == DifficultySetting.allCases.count
        while true {
            let puzzle = generateSquare(side: side, digitSetting: digitSetting, cageOperation: cageOperation,
                                        singleCageUsage: singleCageUsage, using: &rng)
            if acceptAny || !rater.isSupported(puzzle.variant) { return puzzle }
            let rating = ClassicalRating.rating(for: puzzle.asFixture())
            if let band = rater.band(for: puzzle.variant, classicalRating: rating), bands.contains(band) {
                return puzzle
            }
        }
    }
}
