struct CageShape { let offsets: [(dCol: Int, dRow: Int)] }

enum CageShapes {
    static let single = CageShape(offsets: [(0, 0)])
    /// GridCageType.classicCageTypes() minus SINGLE; offsets are (dCol, dRow).
    static let classic: [CageShape] = [
        CageShape(offsets: [(0, 0), (1, 0)]),                       // DOUBLE_HORIZONTAL
        CageShape(offsets: [(0, 0), (0, 1)]),                       // DOUBLE_VERTICAL
        CageShape(offsets: [(0, 0), (1, 0), (2, 0)]),               // TRIPLE_HORIZONTAL
        CageShape(offsets: [(0, 0), (0, 1), (0, 2)]),               // TRIPLE_VERTICAL
        CageShape(offsets: [(0, 0), (1, 0), (0, 1)]),               // ANGLE_RIGHT_BOTTOM
        CageShape(offsets: [(0, 0), (0, 1), (-1, 1)]),              // ANGLE_LEFT_TOP
        CageShape(offsets: [(0, 0), (1, 0), (1, 1)]),               // ANGLE_LEFT_BOTTOM
        CageShape(offsets: [(0, 0), (0, 1), (1, 1)]),               // ANGLE_RIGHT_TOP
        CageShape(offsets: [(0, 0), (1, 0), (0, 1), (1, 1)]),       // SQUARE
        CageShape(offsets: [(0, 0), (0, 1), (0, 2), (1, 0)]),       // L_VERTICAL_SHORT_RIGHT_TOP
        CageShape(offsets: [(0, 0), (1, 0), (2, 0), (2, 1)]),       // L_HORIZONTAL_SHORT_RIGHT_BOTTOM
        CageShape(offsets: [(0, 0), (0, 1), (0, 2), (-1, 2)]),      // L_VERTICAL_SHORT_LEFT_BOTTOM
        CageShape(offsets: [(0, 0), (1, 0), (2, 0), (0, 1)]),       // L_HORIZONTAL_SHORT_LEFT_BOTTOM
    ]
}
