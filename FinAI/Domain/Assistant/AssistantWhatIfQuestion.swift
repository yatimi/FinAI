//
//  AssistantWhatIfQuestion.swift
//  FinAI
//
//  Created by Tommy on 31.12.26.
//

import Foundation

/// A supported question describes exactly one change to the current month's forecast.
struct AssistantWhatIfQuestion {
    private let phrases: [(WhatIfScenario.Change, [String])] = [
        (.additionalExpense, [
            "rent increases by", "my rent increases by", "i spend an extra", "i spend",
            "аренда вырастет на", "аренда увеличится на", "я потрачу",
            "оренда зросте на", "оренда збільшиться на", "я витрачу"
        ]),
        (.additionalIncome, [
            "i earn an extra", "my income increases by", "my salary increases by",
            "зарплата вырастет на", "доход увеличится на", "зарплата зросте на", "дохід зросте на"
        ]),
        (.reducedExpenses, [
            "my expenses decrease by", "rent decreases by", "my rent decreases by",
            "расходы уменьшатся на", "аренда снизится на", "витрати зменшаться на", "оренда знизиться на"
        ]),
        (.reducedIncome, [
            "my income decreases by", "my salary decreases by",
            "доход уменьшится на", "зарплата снизится на", "дохід зменшиться на", "зарплата знизиться на"
        ])
    ]

    func resolve(_ question: String, locale: @autoclosure () -> Locale) throws -> WhatIfDraft? {
        let text = question.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")
            .trimmingCharacters(in: CharacterSet(charactersIn: "?"))
        if text == "what if my expenses or income change" || text == "що буде, якщо зміняться витрати або дохід" {
            return WhatIfDraft()
        }
        let starts = ["what if", "что будет, если", "что будет если", "что если", "а если",
                      "що буде, якщо", "що буде якщо", "що якщо", "а якщо"]
        guard let start = starts.first(where: { text == $0 || text.hasPrefix($0 + " ") }) else { return nil }
        if text == start { return WhatIfDraft() }
        let body = text.dropFirst(start.count + 1)
        for (change, variants) in phrases {
            guard let phrase = variants.first(where: { body.hasPrefix($0 + " ") }) else { continue }
            let value = String(body.dropFirst(phrase.count + 1))
            return try draft(change: change, value: value, locale: locale())
        }
        throw AssistantError.invalidScenario
    }

    private func draft(change: WhatIfScenario.Change, value: String, locale: Locale) throws -> WhatIfDraft {
        let amount: String
        let code: String
        if value.hasPrefix("€") || value.hasSuffix("€") {
            code = "EUR"
            let digits = value.hasPrefix("€") ? value.dropFirst() : value.dropLast()
            amount = digits.trimmingCharacters(in: .whitespaces)
        } else {
            let parts = value.split(separator: " ")
            guard parts.count == 2 else { throw AssistantError.invalidScenario }
            let firstIsCode = parts[0].allSatisfy(\.isLetter)
            let unit = parts[firstIsCode ? 0 : 1]
            code = ["евро", "євро", "euro", "euros"].contains(unit) ? "EUR" : unit.uppercased()
            amount = String(parts[firstIsCode ? 1 : 0])
        }
        // Reject signs and grouping separators to avoid reinterpreting a decimal in another locale.
        let separator = locale.decimalSeparator ?? "."
        let draft = WhatIfDraft(change: change, amount: amount, currencyCode: code)
        guard amount.allSatisfy({ $0.isNumber || String($0) == separator }),
              let scenario = try? draft.scenario(locale: locale), scenario.money.amount > 0 else {
            throw AssistantError.invalidScenario
        }
        return draft
    }
}
