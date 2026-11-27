public enum DigitSetting: String, Codable, Sendable, CaseIterable {
    case firstDigitOne = "FIRST_DIGIT_ONE"
    case firstDigitZero = "FIRST_DIGIT_ZERO"
    case primeNumbers = "PRIME_NUMBERS"
    case fibonacciSequence = "FIBONACCI_SEQUENCE"
    case padovanSequence = "PADOVAN_SEQUENCE"
    case firstDigitMinusTwo = "FIRST_DIGIT_MINUS_TWO"
    case firstDigitMinusFive = "FIRST_DIGIT_MINUS_FIVE"

    /// Ordered digit universe — mirrors gauguin's DigitSetting.numbers (LinkedHashSet, insertion order).
    public var numbers: [Int] {
        switch self {
        case .firstDigitOne: return Array(1...12)
        case .firstDigitZero: return Array(0...11)
        case .primeNumbers: return [1, 2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31]
        case .fibonacciSequence: return [1, 2, 3, 5, 8, 13, 21, 34, 55, 89, 144, 233]
        case .padovanSequence: return [1, 2, 3, 4, 5, 7, 9, 12, 16, 21, 28, 37]
        case .firstDigitMinusTwo: return Array(-2...9)
        case .firstDigitMinusFive: return Array(-5...6)
        }
    }

    public func possibleDigits(amountOfNumbers n: Int) -> [Int] { Array(numbers.prefix(n)) }
    public func maximumDigit(amountOfNumbers n: Int) -> Int { numbers[n - 1] }
}
