package org.piepmeyer.gauguin.fixtures

import kotlinx.serialization.Serializable
import org.piepmeyer.gauguin.difficulty.human.FillSingleCages
import org.piepmeyer.gauguin.difficulty.human.HumanSolverCacheImpl
import org.piepmeyer.gauguin.difficulty.human.HumanSolverStrategies
import org.piepmeyer.gauguin.difficulty.human.HumanSolverStrategyResult
import org.piepmeyer.gauguin.grid.Grid
import org.piepmeyer.gauguin.grid.GridCell

@Serializable
data class TraceStep(val strategy: String, val weight: Int, val changed: List<Int>)

@Serializable
data class HumanTrace(val difficulty: Int, val success: Boolean, val usedNishio: Boolean, val steps: List<TraceStep>)

/**
 * A faithful copy of HumanSolver.solveAndCalculateDifficulty that also records each step.
 * Step name = enum constant minus the leading "A" (e.g. ASinglePossibleInCell -> SinglePossibleInCell).
 * Returns null for non-unique grids where the solver settles on a different solution than the stored one
 * (every cell set but grid.isSolved() false) — gauguin only human-rates unique grids.
 *
 * Deterministic since GridLine now hashes by value (see GridLine.kt); verified to match
 * HumanDifficultyCalculatorImpl across the matrix.
 */
fun traceHumanSolve(source: Grid): HumanTrace? {
    val grid = source.copyWithEmptyUserValues()
    grid.cells.forEach {
        it.possibles = grid.variant.possibleDigits
        it.userValue = null
    }
    val cache = HumanSolverCacheImpl(grid)
    val steps = mutableListOf<TraceStep>()
    var difficulty = FillSingleCages().fillCells(grid)
    var success = true
    var usedNishio = false
    var changed: Collection<GridCell> = emptyList()
    cache.initialize()
    cache.validateAllEntries()

    while (!grid.isSolved()) {
        if (changed.isNotEmpty()) cache.validateEntries(changed)
        val fired =
            HumanSolverStrategies.entries.firstNotNullOfOrNull { e ->
                val r = e.solver.fillCells(grid, cache)
                if (r is HumanSolverStrategyResult.Success) Pair(e, r.changedCells) else null
            }
        if (fired != null) {
            val (e, cells) = fired
            difficulty += e.difficulty
            if (e.isNishio) usedNishio = true
            changed = cells
            steps += TraceStep(e.name.removePrefix("A"), e.difficulty, cells.map { it.cellNumber })
        } else {
            difficulty += 1000
            success = false
            val target = grid.cells.filter { !it.isUserValueSet }.minByOrNull { it.possibles.size }
                ?: return null // non-unique: solver diverged from the stored solution
            changed = grid.setUserValueAndRemovePossibles(target, target.value)
        }
    }
    return HumanTrace(difficulty, success, usedNishio, steps)
}
