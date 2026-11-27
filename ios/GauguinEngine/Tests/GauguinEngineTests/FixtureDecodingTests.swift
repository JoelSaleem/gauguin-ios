import XCTest
@testable import GauguinEngine

final class FixtureDecodingTests: XCTestCase {
    func testDecodesMinimalFixture() throws {
        let jsonText = """
        {
          "variant": {"width":2,"height":2,"showOperators":true,
                      "cageOperation":"OPERATIONS_ALL","digitSetting":"FIRST_DIGIT_ONE",
                      "singleCageUsage":"FIXED_NUMBER"},
          "cells": [
            {"cellNumber":0,"row":0,"column":0,"value":1,"cageId":0},
            {"cellNumber":1,"row":0,"column":1,"value":2,"cageId":0},
            {"cellNumber":2,"row":1,"column":0,"value":2,"cageId":1},
            {"cellNumber":3,"row":1,"column":1,"value":1,"cageId":1}
          ],
          "cages": [
            {"id":0,"action":"ACTION_ADD","result":3,"cellNumbers":[0,1]},
            {"id":1,"action":"ACTION_ADD","result":3,"cellNumbers":[2,3]}
          ],
          "classicalRating": 1.0
        }
        """
        let fixture = try JSONDecoder().decode(FixtureGrid.self, from: Data(jsonText.utf8))
        XCTAssertEqual(fixture.variant.width, 2)
        XCTAssertEqual(fixture.cells.count, 4)
        XCTAssertEqual(fixture.cages.first?.action, .add)
        XCTAssertEqual(fixture.cages[0].cellNumbers, [0, 1])
    }
}
