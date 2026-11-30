import XCTest
@testable import GauguinEngine

/// Ratchets up as strategies are ported (Task G). Target = all with-trace fixtures once all 37 land.
private let parityBaseline = 78
// Note: a trace-step-prefix metric is NOT a reliable ratchet — Swift Set iteration is randomized per run,
// so step ORDER varies run-to-run even though difficulty is confluent (full-solve count is stable). Count only.

final class HumanDifficultyParityTests: XCTestCase {
    func testHumanDifficultyMatchesOracle() throws {
        let fixtures = try Fixtures.all(in: Bundle.module).filter { $0.humanTrace != nil }
        XCTAssertFalse(fixtures.isEmpty, "regenerate fixtures with the trace (Task F)")
        var matches = 0
        for grid in fixtures {
            let oracle = grid.humanTrace!
            let r = HumanDifficulty.rate(grid.puzzle)
            if r.difficulty == oracle.difficulty, r.success == oracle.success, r.usedNishio == oracle.usedNishio {
                matches += 1
            }
        }
        print("HUMAN PARITY: \(matches)/\(fixtures.count) fixtures match the oracle exactly")
        XCTAssertGreaterThanOrEqual(matches, parityBaseline, "regression: fewer fixtures match than the ratchet baseline")
    }

    /// Diagnostic only (NOT asserted): Swift Set iteration is per-run randomized so this wobbles ±~30,
    /// but a correct new strategy batch bumps it by hundreds — eyeball it while porting.
    func testTraceStepPrefixDiagnostic() throws {
        let fixtures = try Fixtures.all(in: Bundle.module).filter { $0.humanTrace != nil }
        var totalMatched = 0
        for grid in fixtures {
            let oracle = grid.humanTrace!.steps
            let g = SolverGrid(puzzle: grid.puzzle); g.prepare()
            let solver = HumanSolver(grid: g)
            _ = solver.solveAndCalculateDifficulty()
            var k = 0
            while k < min(solver.trace.count, oracle.count),
                  solver.trace[k].strategy == oracle[k].strategy,
                  solver.trace[k].changed.sorted() == oracle[k].changed.sorted() { k += 1 }
            totalMatched += k
        }
        print("TRACE PREFIX DIAGNOSTIC: \(totalMatched) steps (noisy; eyeball for big jumps)")
    }

    /// Debug aid: for the first fixture whose difficulty diverges, name the first mismatching trace step.
    func testReportFirstDivergence() throws {
        let fixtures = try Fixtures.all(in: Bundle.module).filter { $0.humanTrace != nil }
        for (i, grid) in fixtures.enumerated() {
            let oracle = grid.humanTrace!
            let g = SolverGrid(puzzle: grid.puzzle); g.prepare()
            let solver = HumanSolver(grid: g)
            let r = solver.solveAndCalculateDifficulty()
            guard r.difficulty != oracle.difficulty else { continue }
            var firstDiff = "end (lengths: mine=\(solver.trace.count) oracle=\(oracle.steps.count))"
            for (j, (mine, theirs)) in zip(solver.trace, oracle.steps).enumerated()
                where mine.strategy != theirs.strategy || mine.changed.sorted() != theirs.changed.sorted() {
                firstDiff = "step \(j): mine=\(mine.strategy)\(mine.changed.sorted()) oracle=\(theirs.strategy)\(theirs.changed.sorted())"
                break
            }
            print("DIVERGENCE fixture #\(i) (\(grid.variant.width)x\(grid.variant.height) \(grid.variant.digitSetting) " +
                  "op=\(grid.variant.cageOperation) showOps=\(grid.variant.showOperators)): " +
                  "mine=\(r.difficulty) oracle=\(oracle.difficulty) | \(firstDiff)")
            return
        }
        print("no difficulty divergence among with-trace fixtures")
    }
}
