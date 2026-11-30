/// Four rectangle-corner cells each with the same 2 possibles (matched across rows/cols) ⇒ remove the shared
/// possibles from the rest of those rows/cols. Ports XWing.kt (weight 120).
struct XWing: HumanStrategy {
    func fillCells(_ grid: SolverGrid, _ cache: SolverCache) -> StrategyResult {
        for x in 0..<(grid.variant.width - 1) {
            for y in 0..<(grid.variant.height - 1) {
                let topLeft = grid.cellAt(y, x).possibles
                guard topLeft.count == 2 else { continue }
                for x2 in (x + 1)..<grid.variant.width {
                    for y2 in (y + 1)..<grid.variant.height {
                        let topRight = grid.cellAt(y, x2).possibles
                        let bottomLeft = grid.cellAt(y2, x).possibles
                        let bottomRight = grid.cellAt(y2, x2).possibles
                        guard topRight.count == 2, bottomLeft.count == 2, bottomRight.count == 2 else { continue }
                        let common = topLeft.intersection(bottomRight)
                        guard !common.isEmpty else { continue }
                        guard (topRight == bottomRight && bottomLeft == topLeft)
                            || (topRight == topLeft && bottomLeft == bottomRight) else { continue }
                        let adj = adjacentCells(grid, y, x, y2, x2)
                        if adj.contains(where: { !$0.possibles.isDisjoint(with: common) }) {
                            for c in adj { c.possibles.subtract(common) }
                            return .success(changed: adj)
                        }
                    }
                }
            }
        }
        return .nothingChanged
    }

    private func adjacentCells(_ grid: SolverGrid, _ y: Int, _ x: Int, _ y2: Int, _ x2: Int) -> [SolverCell] {
        let c1 = grid.cellAt(y, x), c2 = grid.cellAt(y2, x2)
        let corners = Set([grid.cellAt(y, x), grid.cellAt(y, x2), grid.cellAt(y2, x), grid.cellAt(y2, x2)]
            .map { ObjectIdentifier($0) })
        var seen = Set<ObjectIdentifier>()
        var out: [SolverCell] = []
        for c in grid.cellsAtSameRow(c1) + grid.cellsAtSameColumn(c1) + grid.cellsAtSameRow(c2) + grid.cellsAtSameColumn(c2) {
            let id = ObjectIdentifier(c)
            if !corners.contains(id), seen.insert(id).inserted { out.append(c) }
        }
        return out
    }
}
