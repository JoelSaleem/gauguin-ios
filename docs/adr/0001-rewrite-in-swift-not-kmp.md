# Port by rewriting in Swift, not Kotlin Multiplatform

We are porting gauguin to iOS by rewriting it from scratch in Swift/SwiftUI, **not** by reusing gauguin's pure-Kotlin logic core via Kotlin Multiplatform (KMP). The ~9,800-LOC core (`gauguin-core`, `gauguin-human-solver`, `gauguin-grid-creation-via-merge`) has zero `android.*` dependencies and is nearly KMP-ready (coroutines, kotlinx-serialization, Koin, kotlin-logging all have multiplatform variants; only ~18 `java.*` call-sites would need swapping), so KMP was a genuine, cheaper-looking alternative. We chose the rewrite to get a pure-Xcode toolchain with no Kotlin/Native or Gradle in the app build, accepting that we must re-derive the subtle 25-strategy human-solver and its log-based difficulty calibration ourselves.

## Considered Options

- **KMP shared core + SwiftUI** — reuse all the hard logic untouched, pull upstream fixes. Rejected: ongoing Gradle + Kotlin/Native + Xcode hybrid build, and Swift↔Kotlin boundary friction.
- **Lean KenKen inspired by gauguin** — rejected: not a faithful port; abandons the engine that is the point.

## Consequences

- The highest-risk work is re-deriving the engine to exact parity; it must be verified against the original rather than trusted — see [ADR-0002](0002-kotlin-oracle-for-parity.md).
