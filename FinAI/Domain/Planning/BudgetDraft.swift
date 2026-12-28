//
//  BudgetDraft.swift
//  FinAI
//
//  Created by Tommy on 09.10.26.
//

import Foundation

struct BudgetDraft: Equatable, Sendable {
    var category = Category.groceries
    var limit = ""
    var currencyCode = "EUR"

    init() {}

    init(budget: CategoryBudget, locale: Locale) {
        category = budget.category
        limit = LocalizedAmount.text(budget.limit.amount, locale: locale)
        currencyCode = budget.limit.currency.code
    }

    func budget(id: UUID, locale: Locale) throws -> CategoryBudget {
        let currency = try Currency(code: currencyCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased())
        let value = try CategoryBudget(id: id, category: category,
            limit: Money(amount: LocalizedAmount.parse(limit, locale: locale), currency: currency))
        try value.validate()
        return value
    }
}
