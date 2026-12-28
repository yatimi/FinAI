//
//  BudgetBatchTests.swift
//  FinAITests
//
//  Created by Tommy on 14.12.26.
//

import Foundation
import Testing
@testable import FinAI

struct BudgetBatchTests {
    @Test func batchPreservesCurrencyRefundsAndEmptyCategories() throws {
        let euros = try CategoryBudget(id: UUID(), category: .other, limit: Money(amount: 50, currency: .eur))
        let food = try CategoryBudget(id: UUID(), category: .groceries, limit: Money(amount: 70, currency: .eur))
        let rows = try [
            TestFixtures.transaction(amount: 15), TestFixtures.transaction(amount: 5, kind: .refund),
            TestFixtures.transaction(amount: 90, currency: .usd), TestFixtures.transaction(amount: 80, kind: .transfer)
        ]
        let plans = try BudgetPlanningService().progress(
            for: [euros, food], transactions: rows, on: TestFixtures.date, calendar: TestFixtures.calendar
        )
        #expect(plans[euros.id]?.remaining.amount == 40)
        #expect(plans[food.id]?.remaining == food.limit)
    }
}
