import XCTest
@testable import GauguinEngine

final class DigitSettingTests: XCTestCase {
    func testPossibleDigitsAndMaximum() {
        // amountOfNumbers = max(width, height); 6x6 -> 6.
        XCTAssertEqual(DigitSetting.firstDigitOne.possibleDigits(amountOfNumbers: 6), [1, 2, 3, 4, 5, 6])
        XCTAssertEqual(DigitSetting.firstDigitOne.maximumDigit(amountOfNumbers: 6), 6)
        XCTAssertEqual(DigitSetting.primeNumbers.possibleDigits(amountOfNumbers: 6), [1, 2, 3, 5, 7, 11])
        XCTAssertEqual(DigitSetting.firstDigitMinusFive.possibleDigits(amountOfNumbers: 6), [-5, -4, -3, -2, -1, 0])
        XCTAssertEqual(DigitSetting.padovanSequence.possibleDigits(amountOfNumbers: 4), [1, 2, 3, 4])
    }
}
