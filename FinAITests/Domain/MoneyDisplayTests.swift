//
//  MoneyDisplayTests.swift
//  FinAITests
//
//  Created by Tommy on 13.12.26.
//

import Foundation
import Testing
@testable import FinAI

struct MoneyDisplayTests {
    @Test func fractionalUnitsRemainVisibleWithoutLosingCurrencyDefaults() throws {
        let locale = Locale(identifier: "en_US")
        for (code, value, expected) in [("EUR", "0.001", "0.001"), ("JPY", "-0.1", "0.1"),
                                       ("KWD", "1.2", "1.200"), ("EUR", "2", "2.00")] {
            let amount = try #require(Decimal(string: value, locale: locale))
            let money = try Money(amount: amount, currency: Currency(code: code))
            #expect(amount.formatted(money.displayStyle(locale: locale)).contains(expected))
        }
    }
}
