//
//  AssistantRecurringQuestion.swift
//  FinAI
//
//  Created by Tommy on 29.12.26.
//

import Foundation

/// A list of recurring charges is distinct from spending in the Subscriptions category.
struct AssistantRecurringQuestion {
    func resolve(_ question: String, previous: AssistantQuery?) throws -> AssistantQuery? {
        switch AssistantCategoryVocabulary.normalized(question) {
        case "what recurring payments do i have", "show recurring payments", "regular payments", "recurring payments",
             "які в мене регулярні платежі", "покажи регулярні платежі", "регулярні платежі",
             "какие у меня регулярные платежи", "покажи регулярные платежи", "регулярные платежи":
            return .init(kind: .recurringPayments, period: .history)
        case "what subscriptions do i have", "show my subscriptions", "show possible subscriptions", "subscriptions",
             "які в мене підписки", "покажи мої підписки", "підписки",
             "какие у меня подписки", "покажи мои подписки", "подписки":
            return .init(kind: .possibleSubscriptions, period: .history)
        case "only possible subscriptions", "only subscriptions", "and subscriptions",
             "лише підписки", "а підписки", "только подписки", "а подписки":
            guard previous?.kind.isRecurring == true else { throw AssistantError.unsupportedQuestion }
            return .init(kind: .possibleSubscriptions, period: .history)
        case "all recurring payments", "усі регулярні платежі", "все регулярные платежи":
            return .init(kind: .recurringPayments, period: .history)
        default:
            return nil
        }
    }
}
