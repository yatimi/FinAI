//
//  AssistantWhatIfTests.swift
//  FinAI
//
//  Created by Tommy on 31.12.26.
//

import Foundation
import Testing
@testable import FinAI

struct AssistantWhatIfTests {
    private let parser = AssistantWhatIfQuestion()
    private let locale = Locale(identifier: "en_US")

    @Test(arguments: [
        ("Что будет, если аренда вырастет на 200 €?", WhatIfScenario.Change.additionalExpense, "EUR"),
        ("What if rent increases by €200?", .additionalExpense, "EUR"),
        ("Что будет если аренда вырастет на 200 евро?", .additionalExpense, "EUR"),
        ("А якщо оренда зросте на 200 євро?", .additionalExpense, "EUR"),
        ("What if my income increases by USD 200?", .additionalIncome, "USD"),
        ("Що буде, якщо витрати зменшаться на 200 UAH?", .reducedExpenses, "UAH"),
        ("What if my salary decreases by 200 EUR?", .reducedIncome, "EUR")
    ])
    func exactChangeAndCurrency(question: String, change: WhatIfScenario.Change, code: String) throws {
        let draft = try parser.resolve(question, locale: locale)
        #expect(draft == WhatIfDraft(change: change, amount: "200", currencyCode: code))
    }

    @Test func localizedAmountPreservesPrecision() throws {
        let german = Locale(identifier: "de_DE")
        let draft = try #require(try parser.resolve("А если аренда вырастет на 12,50 €?", locale: german))
        #expect(try draft.scenario(locale: german).money.amount == Decimal(string: "12.50"))
        #expect(try parser.resolve("What if?", locale: locale) == WhatIfDraft())
        #expect(try parser.resolve("How much did I spend?", locale: locale) == nil)
    }

    @Test(arguments: ["200", "$200", "-5 EUR", "0 EUR", "200 EUR next month", "200 EUR and income increases by 10 EUR",
                      "200 ABC", "200 EUR USD", "1,000 EUR", "1.2.3 EUR", "200%", "€10€"])
    func rejectsAmbiguousOrUnsupportedChanges(_ value: String) {
        #expect(throws: AssistantError.invalidScenario) {
            try parser.resolve("What if rent increases by " + value + "?", locale: locale)
        }
    }
}
