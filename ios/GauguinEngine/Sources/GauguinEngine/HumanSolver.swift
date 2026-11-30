enum FillSingleCages {
    /// Fill each SINGLE+NONE cage's cell with its result (the givens); return the count.
    static func fill(_ grid: SolverGrid) -> Int {
        var filled = 0
        for cage in grid.cages where cage.action == .none && cage.cellNumbers.count == 1 {
            let cell = grid.cell(cage.cellNumbers[0])
            if !cell.isUserValueSet { grid.setUserValueAndRemovePossibles(cell, cage.result); filled += 1 }
        }
        return filled
    }
}

struct RegistryEntry { let name: String; let weight: Int; let isNishio: Bool; let strategy: HumanStrategy }

enum StrategyRegistry {
    /// MUST stay in gauguin's HumanSolverStrategies order. Append entries as strategies are ported (Task G).
    static let all: [RegistryEntry] = [
        RegistryEntry(name: "SinglePossibleInCell", weight: 2, isNishio: false, strategy: SinglePossibleInCell()),
        RegistryEntry(name: "RemovePossibleWithoutCombination", weight: 4, isNishio: false, strategy: RemovePossibleWithoutCombination()),
        RegistryEntry(name: "SinglePossibleInLine", weight: 5, isNishio: false, strategy: SinglePossibleInLine()),
        RegistryEntry(name: "RemoveImpossibleCombinationInLineBecauseOfSingleCell", weight: 25, isNishio: false,
                      strategy: RemoveImpossibleCombinationInLine()),
        RegistryEntry(name: "NakedPair", weight: 25, isNishio: false, strategy: NakedPair()),
        RegistryEntry(name: "PossibleMustBeContainedInSingleCageInLine", weight: 35, isNishio: false,
                      strategy: PossibleMustBeContainedInSingleCageInLine()),
        RegistryEntry(name: "PossibleMustBeContainedInSingleCageInLineDeleteFromOtherCages", weight: 38, isNishio: false,
                      strategy: PossibleMustBeContainedInSingleCageInLineDeleteFromOtherCages()),
        RegistryEntry(name: "NakedTriple", weight: 50, isNishio: false, strategy: NakedTriple()),
        RegistryEntry(name: "NakedQuartet", weight: 60, isNishio: false, strategy: NakedQuartet()),
        RegistryEntry(name: "HiddenPair", weight: 70, isNishio: false, strategy: HiddenPair()),
        RegistryEntry(name: "SinglePossibleExhaustingTwoLines", weight: 75, isNishio: false,
                      strategy: SinglePossibleExhaustingTwoLines()),
        RegistryEntry(name: "TwoCagesTakeAllPossiblesTwoLines", weight: 78, isNishio: false,
                      strategy: TwoCagesTakeAllPossiblesTwoLines()),
        RegistryEntry(name: "TwoCagesTakeAllPossiblesThreeLines", weight: 79, isNishio: false,
                      strategy: TwoCagesTakeAllPossiblesThreeLines()),
        RegistryEntry(name: "SingleLinePossiblesSum", weight: 80, isNishio: false, strategy: LineSingleCagePossiblesSumSingle()),
        RegistryEntry(name: "TwoCellsPossiblesSumSingleLine", weight: 85, isNishio: false, strategy: TwoCellsPossiblesSumSingleLine()),
        RegistryEntry(name: "TwoCellsPossiblesSumTwoLines", weight: 86, isNishio: false, strategy: TwoCellsPossiblesSumTwoLines()),
        RegistryEntry(name: "TwoCellsPossiblesSumThreeLines", weight: 87, isNishio: false, strategy: TwoCellsPossiblesSumThreeLines()),
        RegistryEntry(name: "GridNumberOfCagesWithPossibleForcesPossibleInCage", weight: 89, isNishio: false,
                      strategy: GridNumberOfCagesWithPossibleForcesPossibleInCage()),
        RegistryEntry(name: "MinMaxSumOneLine", weight: 89, isNishio: false, strategy: MinMaxSumOneLine()),
        RegistryEntry(name: "OddEvenCheckSumSingle", weight: 90, isNishio: false, strategy: OddEvenCheckSumSingle()),
        RegistryEntry(name: "DetectPossiblesBreakingOtherCagesPossiblesDualLines", weight: 95, isNishio: false,
                      strategy: DetectPossiblesBreakingOtherCagesPossiblesDualLines()),
        RegistryEntry(name: "DetectPossibleUsedInLinesByOtherCagesDualLines", weight: 98, isNishio: false,
                      strategy: DetectPossibleUsedInLinesByOtherCagesDualLines()),
        RegistryEntry(name: "GridEachCageWithPossibleMustIncludePossibleOnce", weight: 99, isNishio: false,
                      strategy: GridEachCageWithPossibleMustIncludePossibleOnce()),
        RegistryEntry(name: "DualLinesPossiblesSum", weight: 100, isNishio: false, strategy: LinesSingleCagePossiblesSumDual()),
        RegistryEntry(name: "OddEvenCheckSumDual", weight: 110, isNishio: false, strategy: OddEvenCheckSumDual()),
        RegistryEntry(name: "XWing", weight: 120, isNishio: false, strategy: XWing()),
        RegistryEntry(name: "XWingSameCage", weight: 120, isNishio: false, strategy: XWingSameCage()),
        RegistryEntry(name: "YWing", weight: 124, isNishio: false, strategy: YWing()),
        RegistryEntry(name: "PairOfPossiblesExhaustingTwoLines", weight: 125, isNishio: false,
                      strategy: PairOfPossiblesExhaustingTwoLines()),
        RegistryEntry(name: "MinMaxSumTwoLines", weight: 130, isNishio: false, strategy: MinMaxSumTwoLines()),
        RegistryEntry(name: "TripleLinesPossiblesSum", weight: 140, isNishio: false, strategy: LinesSingleCagePossiblesSumTriple()),
        RegistryEntry(name: "OddEvenCheckSumTriple", weight: 150, isNishio: false, strategy: OddEvenCheckSumTriple()),
        RegistryEntry(name: "GridSumEnforcesCageSum", weight: 160, isNishio: false, strategy: GridSumEnforcesCageSum()),
        RegistryEntry(name: "GridSumOddEvenCheck", weight: 200, isNishio: false, strategy: OddEvenCheckGridSum()),
        RegistryEntry(name: "MinMaxSumThreeLines", weight: 210, isNishio: false, strategy: MinMaxSumThreeLines()),
        RegistryEntry(name: "NishioWithPairs", weight: 250, isNishio: true, strategy: NishioWithPairs()),
        RegistryEntry(name: "AdvancedNishioWithPairs", weight: 350, isNishio: true, strategy: AdvancedNishioWithPairs()),
    ]
}

public struct HumanResult: Equatable { public let success: Bool; public let usedNishio: Bool; public let difficulty: Int }
public struct SolveStep: Equatable { public let strategy: String; public let weight: Int; public let changed: [Int] }

public final class HumanSolver {
    private let grid: SolverGrid
    private let registry: [RegistryEntry]
    public private(set) var trace: [SolveStep] = []

    public init(grid: SolverGrid, avoidNishio: Bool = false) {
        self.grid = grid
        self.registry = avoidNishio ? StrategyRegistry.all.filter { !$0.isNishio } : StrategyRegistry.all
    }

    /// Mirrors HumanSolver.solveAndCalculateDifficulty.
    public func solveAndCalculateDifficulty(avoidReveal: Bool = false) -> HumanResult {
        let cache = SolverCache(grid)
        var difficulty = FillSingleCages.fill(grid)
        var success = true
        var usedNishio = false
        var changedCells: [SolverCell] = []
        cache.initialize(); cache.validateAll()

        while !grid.isSolved() {
            if !changedCells.isEmpty { cache.validate(changedCells) }
            if let step = doProgress(cache) {
                difficulty += step.entry.weight
                if step.entry.isNishio { usedNishio = true }
                changedCells = step.changed
                trace.append(SolveStep(strategy: step.entry.name, weight: step.entry.weight,
                                       changed: step.changed.map(\.cellNumber)))
            } else {
                difficulty += 1000
                success = false
                if avoidReveal { break }
                if !revealUnsolvedCell(&changedCells) { break } // non-unique divergence: stop (won't match oracle)
            }
        }
        return HumanResult(success: success, usedNishio: usedNishio, difficulty: difficulty)
    }

    private func doProgress(_ cache: SolverCache) -> (entry: RegistryEntry, changed: [SolverCell])? {
        for entry in registry {
            if case let .success(changed) = entry.strategy.fillCells(grid, cache) { return (entry, changed) }
        }
        return nil
    }

    /// Reveals the unset cell with fewest possibles; returns false if none remain (non-unique divergence).
    private func revealUnsolvedCell(_ changedCells: inout [SolverCell]) -> Bool {
        guard let target = grid.cells.filter({ !$0.isUserValueSet }).min(by: { $0.possibles.count < $1.possibles.count })
        else { return false }
        changedCells = grid.setUserValueAndRemovePossibles(target, target.value)
        return true
    }
}

public enum HumanDifficulty {
    /// Mirrors HumanDifficultyCalculatorImpl: solve a fresh prepared copy.
    public static func rate(_ puzzle: Puzzle, avoidNishioAndReveal: Bool = false) -> HumanResult {
        let grid = SolverGrid(puzzle: puzzle); grid.prepare()
        return HumanSolver(grid: grid, avoidNishio: avoidNishioAndReveal)
            .solveAndCalculateDifficulty(avoidReveal: avoidNishioAndReveal)
    }
}
