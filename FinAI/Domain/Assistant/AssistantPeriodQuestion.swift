//
//  AssistantPeriodQuestion.swift
//  FinAI
//
//  Created by Tommy on 29.12.26.
//

import Foundation

/// Only explicitly completed months are accepted. A rolling window has different boundaries.
struct AssistantPeriodQuestion {
    static let phrases = [
        "previous three full months", "last three full months", "previous three complete months",
        "previous 3 full months", "last 3 full months",
        "три попередні повні місяці", "попередні три повні місяці", "три минулі повні місяці",
        "три предыдущих полных месяца", "предыдущие три полных месяца", "три прошлых полных месяца"
    ]

    func resolve(_ question: String) throws -> AssistantQuery? {
        let text = AssistantCategoryVocabulary.normalized(question)
        let comparisons = ["compare spending over the", "compare spending in the", "compare spending for the",
                           "compare spending", "порівняй витрати за", "сравни расходы за"]
        if Self.phrases.contains(where: { phrase in comparisons.contains { text == $0 + " " + phrase } }) {
            return AssistantQuery(kind: .comparison, period: .previousThreeFullMonths)
        }
        let prefixes = ["how much did i spend in the", "how much did i spend over the", "spending for the",
                        "скільки я витратив за", "скільки я витратила за", "скільки витратив за",
                        "сколько я потратил за", "сколько я потратила за", "сколько потратил за"]
        if Self.phrases.contains(where: { phrase in prefixes.contains { text == $0 + " " + phrase } }) {
            return AssistantQuery(kind: .spending, period: .previousThreeFullMonths)
        }
        let ambiguous = ["last three months", "last 3 months", "previous three months", "previous 3 months",
                         "останні три місяці", "останні 3 місяці", "последние три месяца", "последние 3 месяца"]
        guard !ambiguous.contains(where: text.contains) else { throw AssistantError.unsupportedQuestion }
        return nil
    }
}
