import SwiftUI
import GauguinEngine

struct NewGameView: View {
    @ObservedObject var model: GameModel
    @Environment(\.dismiss) private var dismiss
    @State private var side = 6
    @State private var digit: DigitSetting = .firstDigitOne
    @State private var operation = "OPERATIONS_ALL"
    @State private var band: DifficultySetting = .medium

    private let operations = ["OPERATIONS_ALL", "OPERATIONS_ADD_SUB", "OPERATIONS_ADD_MULT", "OPERATIONS_MULT"]

    var body: some View {
        NavigationStack {
            Form {
                Picker("Size", selection: $side) { ForEach(4...9, id: \.self) { Text("\($0)×\($0)").tag($0) } }
                Picker("Difficulty", selection: $band) {
                    ForEach(DifficultySetting.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                }
                Picker("Digits", selection: $digit) {
                    ForEach(DigitSetting.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                Picker("Operations", selection: $operation) { ForEach(operations, id: \.self) { Text($0).tag($0) } }
                Button("New Game") {
                    model.newGame(side: side, digitSetting: digit, cageOperation: operation,
                                  singleCageUsage: "FIXED_NUMBER", bands: [band])
                    dismiss()
                }
            }
            .navigationTitle("New Game")
        }
    }
}
