/// The runtime grid (vs FixtureGrid, which is the on-disk oracle DTO).
public struct Puzzle: Sendable, Equatable {
    public var variant: Variant
    public var cells: [Cell]
    public var cages: [Cage]
    public init(variant: Variant, cells: [Cell], cages: [Cage]) {
        self.variant = variant; self.cells = cells; self.cages = cages
    }
}

public extension FixtureGrid {
    var puzzle: Puzzle { Puzzle(variant: variant, cells: cells, cages: cages) }
}
