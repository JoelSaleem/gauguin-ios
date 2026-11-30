import SwiftUI
import GauguinEngine

@MainActor final class GameModel: ObservableObject {
    @Published var grid: PlayGrid
    @Published var notesMode = false
    @Published var isGenerating = false
    private var timer: Timer?
    private let rater: DifficultyRater?

    init() {
        rater = try? DifficultyRater()
        if let saved = GamePersistence.load() { grid = saved } else { grid = GameModel.quickStart() }
        startTimer()
    }

    var digits: [Int] {
        DigitSetting(rawValue: grid.variant.digitSetting)!
            .possibleDigits(amountOfNumbers: max(grid.variant.width, grid.variant.height))
    }

    func select(_ n: Int) { grid.select(n); persist() }
    func input(_ d: Int) { notesMode ? grid.toggleMark(d) : grid.enter(d); persist() }
    func clear() { grid.clearSelected(); persist() }
    func undo() { grid.undo(); persist() }

    func newGame(side: Int, digitSetting: DigitSetting, cageOperation: String,
                 singleCageUsage: String, bands: Set<DifficultySetting>) {
        isGenerating = true
        Task.detached { [rater] in
            var rng = SeededRNG(seed: UInt64(Date().timeIntervalSince1970.bitPattern))
            let puzzle: Puzzle = rater.map {
                Generator.generateInBand(side: side, digitSetting: digitSetting, cageOperation: cageOperation,
                                         singleCageUsage: singleCageUsage, bands: bands, rater: $0, using: &rng)
            } ?? Generator.generateSquare(side: side, digitSetting: digitSetting, cageOperation: cageOperation,
                                          singleCageUsage: singleCageUsage, using: &rng)
            await MainActor.run { self.grid = PlayGrid(puzzle: puzzle); self.isGenerating = false; self.persist() }
        }
    }

    private func persist() { GamePersistence.save(grid) }
    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, !self.grid.isSolved else { return }
                self.grid.elapsed += 1
            }
        }
    }
    private static func quickStart() -> PlayGrid {
        var rng = SeededRNG(seed: 1)
        return PlayGrid(puzzle: Generator.generateSquare(side: 6, digitSetting: .firstDigitOne,
            cageOperation: "OPERATIONS_ALL", singleCageUsage: "FIXED_NUMBER", using: &rng))
    }
}
