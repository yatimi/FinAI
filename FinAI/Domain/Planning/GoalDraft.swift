//
//  GoalDraft.swift
//  FinAI
//
//  Created by Tommy on 08.10.26.
//

import Foundation

struct GoalDraft: Equatable, Sendable {
    var name = ""
    var target = ""
    var saved = "0"
    var currencyCode = "EUR"
    var deadline: Date

    init(deadline: Date) { self.deadline = deadline }

    init(goal: SavingsGoal, locale: Locale) {
        name = goal.name
        target = LocalizedAmount.text(goal.target.amount, locale: locale)
        saved = LocalizedAmount.text(goal.saved.amount, locale: locale)
        currencyCode = goal.target.currency.code
        deadline = goal.deadline
    }

    func goal(id: UUID, locale: Locale) throws -> SavingsGoal {
        let currency = try Currency(code: currencyCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased())
        let goal = try SavingsGoal(
            id: id, name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            target: Money(amount: LocalizedAmount.parse(target, locale: locale), currency: currency),
            saved: Money(amount: LocalizedAmount.parse(saved, locale: locale), currency: currency), deadline: deadline)
        try goal.validate()
        return goal
    }
}
