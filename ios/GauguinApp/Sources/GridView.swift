import SwiftUI
import GauguinEngine

struct GridView: View {
    @ObservedObject var model: GameModel

    var body: some View {
        GeometryReader { geo in
            let w = model.grid.variant.width, h = model.grid.variant.height
            let size = min(geo.size.width / CGFloat(w), geo.size.height / CGFloat(h))
            let dups = model.grid.duplicateCellNumbers()
            ZStack(alignment: .topLeading) {
                ForEach(model.grid.cells, id: \.cellNumber) { cell in
                    cellView(cell, size: size, isDup: dups.contains(cell.cellNumber))
                        .frame(width: size, height: size)
                        .position(x: (CGFloat(cell.column) + 0.5) * size, y: (CGFloat(cell.row) + 0.5) * size)
                        .onTapGesture { model.select(cell.cellNumber) }
                }
            }
            .frame(width: size * CGFloat(w), height: size * CGFloat(h))
        }
        .aspectRatio(CGFloat(model.grid.variant.width) / CGFloat(model.grid.variant.height), contentMode: .fit)
    }

    @ViewBuilder private func cellView(_ cell: PlayCell, size: CGFloat, isDup: Bool) -> some View {
        let b = GridGeometry.borders(cellNumber: cell.cellNumber, in: model.grid)
        let selected = model.grid.selected == cell.cellNumber
        let cage = model.grid.cages.first { $0.id == cell.cageId }!
        ZStack {
            Rectangle().fill(selected ? Color.accentColor.opacity(0.2) : Color(.systemBackground))
            if GridGeometry.clueAnchorCellNumber(for: cage) == cell.cellNumber {
                Text(GridGeometry.clueText(for: cage))
                    .font(.system(size: size * 0.22, weight: .semibold))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(size * 0.06)
            }
            if let v = cell.userValue {
                Text("\(v)").font(.system(size: size * 0.5)).foregroundStyle(isDup ? .red : .primary)
            } else if !cell.marks.isEmpty {
                marksView(cell.marks, size: size)
            }
        }
        .overlay(CageBorder(edges: b).stroke(Color.primary, lineWidth: 2))
        .overlay(Rectangle().stroke(Color.secondary.opacity(0.3), lineWidth: 0.5))
    }

    private func marksView(_ marks: Set<Int>, size: CGFloat) -> some View {
        let digits = model.digits
        let cols = Int(ceil(Double(digits.count).squareRoot()))
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: cols), spacing: 0) {
            ForEach(digits, id: \.self) { d in
                Text(marks.contains(d) ? "\(d)" : " ").font(.system(size: size * 0.18)).foregroundStyle(.secondary)
            }
        }.padding(size * 0.08)
    }
}

/// Draws only the cage-boundary edges thickly.
struct CageBorder: Shape {
    let edges: GridGeometry.Edges
    func path(in r: CGRect) -> Path {
        var p = Path()
        if edges.top { p.move(to: r.topLeft); p.addLine(to: r.topRight) }
        if edges.bottom { p.move(to: r.bottomLeft); p.addLine(to: r.bottomRight) }
        if edges.left { p.move(to: r.topLeft); p.addLine(to: r.bottomLeft) }
        if edges.right { p.move(to: r.topRight); p.addLine(to: r.bottomRight) }
        return p
    }
}

private extension CGRect {
    var topLeft: CGPoint { CGPoint(x: minX, y: minY) }
    var topRight: CGPoint { CGPoint(x: maxX, y: minY) }
    var bottomLeft: CGPoint { CGPoint(x: minX, y: maxY) }
    var bottomRight: CGPoint { CGPoint(x: maxX, y: maxY) }
}
