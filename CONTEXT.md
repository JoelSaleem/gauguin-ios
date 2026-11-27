# Gauguin iOS

A from-scratch Swift/SwiftUI port of [gauguin](https://github.com/meikpiep/gauguin) — a KenKen/Calcudoku puzzle — targeting personal iOS use, aiming for exact behavioural parity with the original engine. GPLv3 (a Swift translation of GPL'd code is a derivative work; no obligations for personal, non-distributed use).

## Language

**KenKen** (Calcudoku):
The puzzle genre: fill a grid so each row and column holds the digit set once, and each cage satisfies its arithmetic clue.
_Avoid_: Mathdoku, KenDoku (trademarked synonyms).

**Grid**:
The width×height board of cells to be filled; may be rectangular, not only square.

**Grid size**:
A grid's `width × height`; the digit count equals the longer side.
_Avoid_: dimension, order.

**Cell**:
One square of the grid, holding one final digit and a set of possibles.

**Cage**:
A connected group of cells sharing one arithmetic clue.
_Avoid_: block, group, region, zone.

**Cage operation**:
The arithmetic that combines a cage's cells to its target (+, −, ×, ÷, or a single fixed value).
_Avoid_: operator (use for the glyph only).

**Target**:
The number a cage's cells must produce under its cage operation.
_Avoid_: clue, result, hint.

**Digit setting**:
Which number set fills the grid: 1..N, 0..N−1, primes, Fibonacci, Padovan, or negative ranges.
_Avoid_: number range, alphabet.

**Possibles**:
The candidate digits not yet eliminated for a cell (the "pencil marks").
_Avoid_: candidates, notes, marks.

**Game variant**:
The full parameterisation of a puzzle: grid size + digit setting + cage-operation set + single-cage usage + show-operators.
_Avoid_: mode, config, preset.

**Single-cage usage**:
The policy for one-cell cages: fixed number / none / dynamic.

**Show-operators**:
Whether cage operators are revealed; the off state is **no-operator mode**, where the player must deduce each cage's operation.

**Difficulty setting**:
The requested difficulty band generation targets: very-easy, easy, medium, hard, extreme.
_Avoid_: level; "difficulty" unqualified.

**Difficulty rating**:
The numeric score of how hard one specific grid is, derived by simulating the human solver. Distinct from difficulty setting.
_Avoid_: score, rank; "difficulty" unqualified.

**Human solver**:
The engine that solves a grid using human-style logical strategies (never brute force); its effort is what produces a grid's difficulty rating.

**Strategy**:
One named logical deduction technique the human solver applies (e.g. NakedPair, HiddenPair, Nishio).
_Avoid_: rule, heuristic, step.

**Exact cover / DLX**:
The combinatorial method (Dancing Links / Algorithm X) used to generate grids that have a unique solution.

**Parity** _(project term)_:
Behavioural equality between this port and gauguin. Always qualified: **engine parity** = identical puzzles and difficulty ratings (the goal); **UI parity** = identical look (explicitly a non-goal).

**Oracle** _(project term)_:
gauguin's retained Kotlin modules, run to emit golden fixtures (grid, solution, difficulty rating, per-strategy trace) that the Swift port is tested against.

## Relationships

- A **Grid** is partitioned into one or more **Cages**; every **Cell** belongs to exactly one **Cage**.
- A **Cage** has exactly one **Cage operation** and one **Target**, over one or more **Cells**.
- A **Game variant** fully determines how a **Grid** is generated.
- The **Human solver** applies **Strategies** to a **Grid** to compute its **Difficulty rating**; a **Difficulty setting** is the band that generation aims that rating at.
- The **Oracle** emits golden outputs that define **engine parity** for the Swift port.

## Example dialogue

> **Dev:** "When we generate a HARD 6×6, is HARD the difficulty rating?"
> **Domain expert:** "No — HARD is the **difficulty setting**, the band we aim for. The **difficulty rating** is the exact score the **human solver** gives the grid we actually produced; generation keeps trying grids until the rating lands in the HARD band."
> **Dev:** "And 'parity' means it looks like gauguin?"
> **Domain expert:** "Parity means **engine parity** — same puzzles, same ratings. The SwiftUI look is deliberately native; **UI parity** is not a goal."

## Flagged ambiguities

- "difficulty" meant both the requested band and the computed score — resolved: **Difficulty setting** (requested band) vs **Difficulty rating** (computed score).
- "parity" was ambiguous between look and behaviour — resolved: **engine parity** (in scope) vs **UI parity** (out of scope).
- "operator" vs "operation" — resolved: **Cage operation** is the arithmetic; "operator" refers only to the displayed glyph.
