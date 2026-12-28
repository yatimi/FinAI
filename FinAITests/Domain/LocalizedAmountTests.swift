//
//  LocalizedAmountTests.swift
//  FinAITests
//
//  Created by Tommy on 13.12.26.
//

import Foundation
import Testing
@testable import FinAI

struct LocalizedAmountTests {
    @Test(arguments: ["ar_EG", "de_DE", "fr_FR", "en_US"])
    func unchangedAmountsSurviveEditing(identifier: String) throws {
        let locale = Locale(identifier: identifier)
        let original = try TestFixtures.transaction(amount: Decimal(1234) / 100)
        let draft = TransactionEditDraft(transaction: original, locale: locale)
        #expect(try draft.transaction(replacing: original, locale: locale) == original)
        var budget = BudgetDraft()
        budget.limit = draft.amount
        #expect(try budget.budget(id: UUID(), locale: locale).limit == original.money)
    }

    @Test func arabicInputRejectsMalformedGroups() throws {
        let locale = Locale(identifier: "ar_EG")
        #expect(try LocalizedAmount.parse("١٬٢٣٤٫٥٦", locale: locale) == Decimal(123456) / 100)
        #expect(throws: ImportError.invalidAmount) { try LocalizedAmount.parse("١٬٢٣٫٤", locale: locale) }
        #expect(throws: ImportError.invalidAmount) { try LocalizedAmount.parse("1.234", locale: locale) }
        #expect(throws: ImportError.invalidAmount) { try LocalizedAmount.parse("1,234", locale: locale) }
    }
}
