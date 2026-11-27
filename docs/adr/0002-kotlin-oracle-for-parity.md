# Keep a true fork so gauguin's Kotlin is an in-repo parity oracle

We keep this project as a **true GitHub fork** of `meikpiep/gauguin` and retain its Kotlin modules (`gauguin-core`, `gauguin-human-solver`, `gauguin-grid-creation-via-merge`) in-repo as a living test **oracle**, rather than starting a fresh Swift-only repository. A small Kotlin/JVM harness emits golden fixtures — grid, solution, difficulty rating, and the **ordered per-strategy trace** — that the Swift port is asserted against. We did this because matching gauguin's log-based difficulty calibration across 25 interacting strategies is otherwise effectively unverifiable, and keeping the original code in-repo makes the oracle free to regenerate and trivial to keep current with upstream.

## Consequences

- The repository is tri-lingual: the Swift product, the Kotlin oracle, and the original Android app (`gauguin-app`), which we let rot rather than delete.
- Two separate toolchains: Xcode (app) and JDK 21 + Gradle (oracle). The oracle is dev/test-only and ships nothing into the iOS build.
- The per-strategy trace is the primary debugging tool: when a difficulty rating diverges, the trace localises which strategy diverged.
- Upstream Kotlin fixes can be pulled into the oracle, then re-mirrored into the Swift port.
