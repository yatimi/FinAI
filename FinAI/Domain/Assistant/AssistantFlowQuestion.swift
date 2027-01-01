//
//  AssistantFlowQuestion.swift
//  FinAI
//
//  Created by Tommy on 29.12.26.
//

import Foundation

/// Only complete questions select a tool. Never drop qualifiers such as a specific account or income source.
struct AssistantFlowQuestion {
    func resolve(_ question: String) -> AssistantQuery? {
        let text = AssistantCategoryVocabulary.normalized(question)
        let income = ["how much did i earn", "what was my income", "what is my income", "income",
                      "скільки я заробив", "скільки я заробила", "який мій дохід", "дохід",
                      "сколько я заработал", "сколько я заработала", "какой у меня доход", "доход"]
        let cashFlow = ["what was my cash flow", "what is my cash flow", "cash flow", "net cash flow",
                        "який мій грошовий потік", "грошовий потік",
                        "какой у меня денежный поток", "какой мой денежный поток", "денежный поток"]
        for (prefixes, kind) in [(income, AssistantQuery.Kind.income), (cashFlow, .cashFlow)] {
            for prefix in prefixes where text == prefix || text.hasPrefix(prefix + " ") {
                let suffix = text.dropFirst(prefix.count).trimmingCharacters(in: .whitespaces)
                switch suffix {
                case "", "this month", "за цей місяць", "цього місяця", "за этот месяц", "в этом месяце":
                    return AssistantQuery(kind: kind)
                case "last month", "за минулий місяць", "минулого місяця", "за прошлый месяц", "в прошлом месяце":
                    return AssistantQuery(kind: kind, period: .lastMonth)
                default:
                    if AssistantPeriodQuestion.phrases.contains(where: {
                        suffix == "over the " + $0 || suffix == "in the " + $0 || suffix == "за " + $0
                    }) {
                        return AssistantQuery(kind: kind, period: .previousThreeFullMonths)
                    }
                }
            }
        }
        return nil
    }

    func followUp(_ text: String) -> AssistantQuery.Kind? {
        switch text {
        case "and income", "and my income", "а дохід", "а доход": .income
        case "and cash flow", "and my cash flow", "а грошовий потік", "а денежный поток": .cashFlow
        default: nil
        }
    }
}
