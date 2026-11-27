package org.piepmeyer.gauguin.fixtures

import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import org.piepmeyer.gauguin.creation.GridCreator
import org.piepmeyer.gauguin.difficulty.GameDifficultyRater
import org.piepmeyer.gauguin.difficulty.GridDifficultyCalculator
import org.piepmeyer.gauguin.grid.Grid
import org.piepmeyer.gauguin.grid.GridSize
import org.piepmeyer.gauguin.options.DigitSetting
import org.piepmeyer.gauguin.options.GameOptionsVariant
import org.piepmeyer.gauguin.options.GameVariant
import org.piepmeyer.gauguin.options.GridCageOperation
import org.piepmeyer.gauguin.options.SingleCageUsage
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
    val difficultyBand: String?,
)

private val difficultyRater = GameDifficultyRater()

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
        difficultyBand = difficultyRater.difficulty(this)?.name,
    )

fun main() {
    val outDir = File("ios/GauguinEngine/Tests/GauguinEngineTests/Fixtures")
    outDir.mkdirs()
    val json = Json { prettyPrint = true }

    val sizes = listOf(GridSize(4, 4), GridSize(5, 5), GridSize(6, 6), GridSize(5, 6))
    var index = 0

    // Operator-mode matrix: every digit setting x cage operation x single-cage usage.
    for (size in sizes) {
        for (ds in DigitSetting.entries) {
            for (op in GridCageOperation.entries) {
                for (usage in listOf(SingleCageUsage.FIXED_NUMBER, SingleCageUsage.DYNAMIC, SingleCageUsage.NO_SINGLE_CAGES)) {
                    val options =
                        GameOptionsVariant.createClassic(ds)
                            .copy(cageOperation = op, singleCageUsage = usage, showOperators = true)
                    val variant = GameVariant(size, options)
                    val grid = GridCreator(variant).createRandomizedGridWithCages()
                    File(outDir, "op_${size.width}x${size.height}_${ds.name}_${op.name}_${usage.name}_$index.json")
                        .writeText(json.encodeToString(grid.toFixture()))
                    index++
                }
            }
        }
    }

    // No-operator mode: operations are hidden, so vary size + digit setting only.
    for (size in sizes) {
        for (ds in DigitSetting.entries) {
            val options =
                GameOptionsVariant.createClassic(ds)
                    .copy(cageOperation = GridCageOperation.OPERATIONS_ALL, showOperators = false)
            val variant = GameVariant(size, options)
            val grid = GridCreator(variant).createRandomizedGridWithCages()
            File(outDir, "noop_${size.width}x${size.height}_${ds.name}_$index.json")
                .writeText(json.encodeToString(grid.toFixture()))
            index++
        }
    }
    println("Total $index fixtures.")
}
