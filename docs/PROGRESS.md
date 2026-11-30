# Gauguin iOS — Port Progress

Status of the from-scratch Swift/SwiftUI port (roadmap: `docs/superpowers/plans/`).

## Plans

| Plan | Scope | Status |
|------|-------|--------|
| 1 | Kotlin oracle (`:fixtures`) → golden JSON fixtures; Swift `GauguinEngine` pkg; solution validator | ✅ done |
| 2 | Variant model + **classical-rating** parity over the full variant matrix (1e-9) | ✅ done |
| 3 | Square **generator** (backtracking Latin square + cage formation + uniqueness) | ✅ done (3b rectangular deferred) |
| 5 | **Difficulty bands** from bundled thresholds + generate-in-band | ✅ done |
| 4 | **Human solver** `humanDifficulty` parity (37 strategies) | ✅ done — all 37 strategies, 189/189 fixtures exact |
| 6 | **SwiftUI app** (play/difficulty/marks/undo/save-resume/win) | 🟡 engine logic tested; app source written, not yet built (needs Xcode env) |

## How it's verified

- Oracle = gauguin's retained Kotlin (`gauguin-core`, `gauguin-human-solver`, …) emits golden fixtures
  (`fixtures/.../FixtureExporter.kt`): grid, solution, `classicalRating`, `difficultyBand`, and a per-step
  `humanTrace`. The Swift engine consumes the **same** fixtures and must reproduce the outputs.
- Engine tests: `cd ios/GauguinEngine && swift test --disable-sandbox` (30 tests green).
- Oracle regen: `./gradlew :fixtures:run` (seeded → reproducible; writes to the Swift test resources).

## Key findings / decisions this port

- **gauguin's human solver was non-deterministic** — `GridLine` (a data class) hashed `grid` (identity hashCode),
  so `HashSet<GridLine>` iteration order (which cage a "return-on-first" strategy reduced) varied per Grid
  instance → `humanDifficulty` depended on JVM object addresses. Fixed: value-based `GridLine.hashCode`
  (`31*type.ordinal+lineNumber`). The solver is **confluent** for line order (verified), so Swift uses simple
  index order.
- Oracle generation is **seeded** (`SeededRandomizer`) → fixtures reproducible (no git churn).
- `swift test`/`build` need **`--disable-sandbox`** in this environment (SwiftPM can't nest its sandbox).

## Remaining work

### Plan 4 — DONE ✅
All 37 strategies ported; `HumanDifficultyParityTests` asserts 189/189 fixtures match the oracle's `humanDifficulty`.
**Caveat:** full `swift test` is now ~20 min (the parity test runs the Nishio trial-solver over 189 fixtures); trim/
filter the fixture set if that becomes painful.

### Engine follow-up — Plan 3b (rectangular generator), deferred
The square `Generator` (Plan 3) doesn't generate rectangular grids (gauguin uses a separate merging algorithm,
`gauguin-grid-creation-via-merge`). The rest of the engine (rating, bands, human solver, validator) already handles
rectangular. Only needed if the app offers rectangular new-games.

### Plan 6 — build the app (needs a full Xcode environment, not this sandbox)
Source is complete in `ios/GauguinApp/Sources/` + `project.yml`. See `ios/GauguinApp/SETUP.md`:
generate the project (XcodeGen or Xcode GUI), link the local `GauguinEngine` package, build/run on a simulator.
Expect minor SwiftUI compile fixes on first build (views were written against the engine API but not compiled here).
To show `humanDifficulty` in-app, wire `HumanDifficulty.rate(_:)` once Plan 4 finishes.
