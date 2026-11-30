/// Nishio trial solver — ports NishioCore.kt + NishioResult.kt. Tries a possible in a cell and propagates
/// (naked singles → delete-possibles → naked-pairs) until solved, a contradiction, or no progress.
enum NishioResult {
    case nothingFound
    case contradictions
    case solved(SolverGrid)
    var hasFindings: Bool { if case .nothingFound = self { return false } else { return true } }
}

final class NishioCore {
    private let grid: SolverGrid
    private let possiblesByCage: [Int: [[Int]]]
    private let cell: SolverCell
    private let possible: Int

    init(grid: SolverGrid, possiblesByCage: [Int: [[Int]]], cell: SolverCell, possible: Int) {
        self.grid = grid; self.possiblesByCage = possiblesByCage; self.cell = cell; self.possible = possible
    }

    func tryWithNishio() -> NishioResult {
        let tryGrid = grid.copyForTrial()
        tryGrid.setUserValueAndRemovePossibles(tryGrid.cell(cell.cellNumber), possible)
        while true {
            if let single = tryGrid.cells.first(where: { $0.possibles.count == 1 }) {
                tryGrid.setUserValueAndRemovePossibles(single, single.possibles.first!)
                if tryGrid.cells.contains(where: { !$0.isUserValueSet && $0.possibles.isEmpty })
                    || !tryGrid.isUserMathCorrect(tryGrid.cageOf(single)) {
                    return .contradictions
                }
            } else {
                if tryGrid.cells.allSatisfy({ $0.isUserValueSet }) { return .solved(tryGrid) }
                if !detectPossibles(tryGrid) { return .nothingFound }
            }
        }
    }

    func applyFindings(_ result: NishioResult) -> [SolverCell] {
        switch result {
        case .contradictions:
            if cell.possibles.count == 2 {
                let other = cell.possibles.first { $0 != possible }!
                return grid.setUserValueAndRemovePossibles(cell, other)
            }
            cell.possibles.remove(possible)
            return [cell]
        case let .solved(solved):
            let unset = grid.cells.filter { !$0.isUserValueSet }
            for c in unset {
                grid.setUserValueAndRemovePossibles(grid.cell(c.cellNumber), solved.cell(c.cellNumber).userValue!)
            }
            return unset
        case .nothingFound:
            return []
        }
    }

    private func detectPossibles(_ tryGrid: SolverGrid) -> Bool {
        if tryToDeletePossibles(tryGrid) { return true }
        return tryToDetectNakedPairs(tryGrid)
    }

    private func tryToDeletePossibles(_ tryGrid: SolverGrid) -> Bool {
        var deleted = false
        for cage in tryGrid.cages {
            let cells = tryGrid.cageCells(cage)
            guard cells.contains(where: { !$0.isUserValueSet }) else { continue }
            let combos = possiblesByCage[cage.id]!
            let newPossibles = combos.filter { combo in
                zip(cells, combo).allSatisfy { c, d in c.isUserValueSet ? c.userValue == d : c.possibles.contains(d) }
            }
            for (idx, c) in cells.enumerated() {
                let valid = Set(newPossibles.map { $0[idx] })
                for p in c.possibles.sorted() where !valid.contains(p) { c.possibles.remove(p); deleted = true }
            }
        }
        return deleted
    }

    private func tryToDetectNakedPairs(_ tryGrid: SolverGrid) -> Bool {
        for line in GridLinesProvider(grid: tryGrid).allLines() {
            let twoPoss = line.cells().filter { !$0.isUserValueSet && $0.possibles.count == 2 }
            for first in twoPoss {
                for second in twoPoss where first !== second && first.possibles == second.possibles {
                    let pair = first.possibles
                    let targets = line.cells().filter {
                        $0 !== first && $0 !== second && !$0.isUserValueSet && !$0.possibles.isDisjoint(with: pair)
                    }
                    if !targets.isEmpty {
                        for t in targets { t.possibles.subtract(pair) }
                        return true
                    }
                }
            }
        }
        return false
    }
}
