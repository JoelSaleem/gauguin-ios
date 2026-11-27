package org.piepmeyer.gauguin.fixtures

import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import org.piepmeyer.gauguin.creation.GridCreator
import org.piepmeyer.gauguin.difficulty.GridDifficultyCalculator
import org.piepmeyer.gauguin.grid.Grid
import org.piepmeyer.gauguin.grid.GridSize
import org.piepmeyer.gauguin.options.GameOptionsVariant
import org.piepmeyer.gauguin.options.GameVariant
import java.io.File

@Serializable
data class FixtureVariant(
    val width: Int,
    val height: Int,
    val showOperators: Boolean,
    val cageOperation: String,
    val digitSetting: String,
    val singleCageUsage: String,
)

@Serializable
data class FixtureCell(
    val cellNumber: Int,
    val row: Int,
    val column: Int,
    val value: Int,
    val cageId: Int,
)

@Serializable
data class FixtureCage(
    val id: Int,
    val action: String,
    val result: Int,
    val cellNumbers: List<Int>,
)

@Serializable
data class FixtureGrid(
    val variant: FixtureVariant,
    val cells: List<FixtureCell>,
    val cages: List<FixtureCage>,
    val classicalRating: Double,
)

private fun Grid.toFixture(): FixtureGrid =
    FixtureGrid(
        variant =
            FixtureVariant(
                width = variant.width,
                height = variant.height,
                showOperators = variant.options.showOperators,
                cageOperation = variant.options.cageOperation.name,
                digitSetting = variant.options.digitSetting.name,
                singleCageUsage = variant.options.singleCageUsage.name,
            ),
        cells = cells.map { FixtureCell(it.cellNumber, it.row, it.column, it.value, it.cage().id) },
        cages = cages.map { c -> FixtureCage(c.id, c.action.name, c.result, c.cells.map { it.cellNumber }) },
        classicalRating = GridDifficultyCalculator(this).calculate(),
    )

fun main() {
    val outDir = File("ios/GauguinEngine/Tests/GauguinEngineTests/Fixtures")
    outDir.mkdirs()
    val json = Json { prettyPrint = true }

    val squareSizes = listOf(4, 6, 9)
    var index = 0
    for (side in squareSizes) {
        repeat(10) {
            val variant = GameVariant(GridSize(side, side), GameOptionsVariant.createClassic())
            val grid = GridCreator(variant).createRandomizedGridWithCages()
            File(outDir, "grid_${side}x${side}_${index}.json").writeText(json.encodeToString(grid.toFixture()))
            index++
        }
    }
    println("Wrote $index fixtures to ${outDir.absolutePath}")
}
