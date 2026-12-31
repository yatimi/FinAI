//
//  AssistantFollowUp.swift
//  FinAI
//
//  Created by Tommy on 19.10.26.
//

import Foundation

/// Only explicit refinements inherit the last successful query.
struct AssistantFollowUp: Sendable {
    func resolve(_ question: String, previous: AssistantQuery?) throws -> AssistantQuery? {
        let original = question.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "?.!"))
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
        let text = original.lowercased()
        if let kind = AssistantFlowQuestion().followUp(text) {
            guard let previous, previous.kind.isFlow else { throw AssistantError.unsupportedQuestion }
            return AssistantQuery(kind: kind, period: previous.period)
        }
        if ["compare with the preceding three months", "порівняй із попередніми трьома місяцями",
            "сравни с предыдущими тремя месяцами"].contains(text) {
            guard var query = previous, query.kind.isSpending, query.period == .previousThreeFullMonths else {
                throw AssistantError.unsupportedQuestion
            }
            query.kind = .comparison
            return query
        }
        for prefix in ["and at ", "what about at ", "а в ", "а у "] where text.hasPrefix(prefix) {
            guard let previous else { throw AssistantError.unsupportedQuestion }
            return try applying(merchant: String(original.dropFirst(prefix.count)), to: previous)
        }
        if AssistantPeriodQuestion.phrases.contains(where: {
            text == "and the " + $0 || text == "and over the " + $0 || text == "а за " + $0
        }) {
            guard let previous, !previous.kind.usesReportingDay else { throw AssistantError.unsupportedQuestion }
            return applying(.previousThreeFullMonths, to: previous)
        }
        let period: AssistantQuery.Period
        switch text {
        case "and last month", "what about last month", "а за прошлый месяц", "а за минулий місяць":
            period = .lastMonth
        case "and this month", "what about this month", "а за этот месяц", "а за цей місяць":
            period = .thisMonth
        default:
            return nil
        }
        guard let previous, !previous.kind.usesReportingDay else { throw AssistantError.unsupportedQuestion }
        return applying(period, to: previous)
    }

    func applying(merchant: String, to previous: AssistantQuery) throws -> AssistantQuery {
        guard previous.kind.isSpending, !merchant.isEmpty, merchant != previous.excludedMerchant else {
            throw AssistantError.unsupportedQuestion
        }
        var query = previous
        if query.kind != .comparison { query.kind = .merchant }
        query.merchant = merchant
        return query
    }

    func requestsTransactions(_ question: String) -> Bool {
        ["show transactions", "show the transactions", "show these transactions",
         "покажи операції", "покажи ці операції", "покажи операции", "покажи эти операции"]
            .contains(AssistantCategoryVocabulary.normalized(question))
    }

    func isRentRefinement(_ question: String) -> Bool {
        ["without rent", "and without rent", "а без аренды", "без аренды", "а без оренди", "без оренди"]
            .contains(AssistantCategoryVocabulary.normalized(question))
    }

    func applying(_ period: AssistantQuery.Period, to previous: AssistantQuery) -> AssistantQuery {
        var query = previous
        query.period = period
        return query
    }
}
