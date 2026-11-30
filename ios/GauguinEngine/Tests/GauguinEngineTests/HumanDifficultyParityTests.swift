import XCTest
@testable import GauguinEngine

/// Ratchets up as strategies are ported (Task G). Target = all with-trace fixtures once all 37 land.
private let parityBaseline = 78
/// Finer signal: sum over fixtures of the matching-prefix length of Swift's solve trace vs the oracle's.
/// Correct strategies lengthen prefixes; a buggy one shortens them. Ratchet up as strategies land.
private let tracePrefixBaseline = 10619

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

    func testTraceStepPrefixMatch() throws {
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
                  solver.trace[k].changed.sorted() == oracle[k].changed.sorted() {
                k += 1
            }
            totalMatched += k
        }
        print("TRACE PREFIX MATCH: \(totalMatched) steps across \(fixtures.count) fixtures")
        XCTAssertGreaterThanOrEqual(totalMatched, tracePrefixBaseline, "regression: shorter matching trace prefixes")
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
