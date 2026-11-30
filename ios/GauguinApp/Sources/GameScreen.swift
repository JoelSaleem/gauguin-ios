import SwiftUI

struct GameScreen: View {
    @StateObject private var model = GameModel()
    @State private var showNew = false
    var body: some View {
        VStack {
            HStack {
                Text(timeString(model.grid.elapsed)).monospacedDigit()
                Spacer()
                Button { showNew = true } label: { Image(systemName: "plus.circle") }
            }.padding(.horizontal)
            if model.isGenerating { ProgressView("Generating…").frame(maxHeight: .infinity) } else { GridView(model: model).padding() }
            Spacer()
            NumberPadView(model: model)
        }
        .overlay { if model.grid.isSolved { WinBanner() } }
        .sheet(isPresented: $showNew) { NewGameView(model: model) }
    }
    private func timeString(_ t: TimeInterval) -> String { String(format: "%02d:%02d", Int(t) / 60, Int(t) % 60) }
}

struct WinBanner: View {
    var body: some View {
        Text("Solved! 🎉").font(.largeTitle.bold())
            .padding(40).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
    }
}
