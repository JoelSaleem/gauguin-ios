import SwiftUI

struct NumberPadView: View {
    @ObservedObject var model: GameModel
    var body: some View {
        VStack(spacing: 8) {
            Toggle("Notes", isOn: $model.notesMode).fixedSize()
            let digits = model.digits
            let cols = Array(repeating: GridItem(.flexible()), count: min(digits.count, 6))
            LazyVGrid(columns: cols, spacing: 8) {
                ForEach(digits, id: \.self) { d in
                    Button("\(d)") { model.input(d) }
                        .frame(maxWidth: .infinity, minHeight: 44).buttonStyle(.bordered)
                }
            }
            HStack {
                Button { model.clear() } label: { Label("Clear", systemImage: "delete.left") }
                Button { model.undo() } label: { Label("Undo", systemImage: "arrow.uturn.backward") }
            }.buttonStyle(.bordered)
        }.padding()
    }
}
