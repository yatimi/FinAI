//
//  FinancialAssistant.swift
//  FinAI
//
//  Created by Tommy on 18.10.26.
//

import Foundation

/// Read-only tools. Model output selects a query; Swift owns its scope and arithmetic.
struct FinancialAssistant: Sendable {
    func answer(_ query: AssistantQuery, snapshot: FinanceSnapshot, date: Date, calendar: Calendar) throws -> AssistantAnswer {
        try Task.checkCancellation()
        var resolved = query
        if let category = query.category {
            guard AssistantCategoryVocabulary.categories.contains(category) else {
                throw AssistantError.unsupportedQuestion
            }
        }
        if query.kind == .merchant {
            guard let supplied = query.merchant else { throw AssistantError.unsupportedQuestion }
            resolved.merchant = try merchant(named: supplied, in: snapshot)
        } else {
            guard query.merchant == nil else { throw AssistantError.unsupportedQuestion }
        }
        if let excluded = query.excludedMerchant {
            resolved.excludedMerchant = try merchant(named: excluded, in: snapshot)
        }
        guard resolved.merchant == nil || resolved.merchant != resolved.excludedMerchant else {
            throw AssistantError.unsupportedQuestion
        }
        let interval = try resolved.period.interval(on: date, calendar: calendar)
        let transactions = snapshot.transactions.filter(resolved.includes)
        try Task.checkCancellation()
        if query.period == .previousThreeFullMonths {
            guard query.kind != .comparison else { throw AssistantError.unsupportedQuestion }
            let summaries = try FinanceSummaryService().summarize(transactions, from: interval.start, to: interval.end)
            try Task.checkCancellation()
            return AssistantAnswer(query: resolved, interval: interval, totals: summaries.map(\.netSpending),
                                   comparison: nil, categoryChanges: [])
        }
        let service = SpendingAnalyticsService()
        let report = try service.analyze(transactions, date: interval.start, calendar: calendar)
        var changes: [CategorySpendingChange] = []
        if query.kind == .comparison {
            let previousRows = transactions.filter { $0.date >= report.previousMonth && $0.date < report.month }
            let previous = try service.analyze(previousRows, date: report.previousMonth, calendar: calendar)
            for currency in report.currencies {
                try Task.checkCancellation()
                let old = previous.currencies.first { $0.currency == currency.currency }
                for category in Category.allCases {
                    let current = currency.categories.first { $0.group == .category(category) }?.netSpending ?? .zero(currency.currency)
                    let prior = old?.categories.first { $0.group == .category(category) }?.netSpending ?? .zero(currency.currency)
                    let change = try current.subtracting(prior)
                    if change.amount != 0 { changes.append(CategorySpendingChange(category: category, change: change)) }
                }
            }
            changes.sort {
                if $0.change.currency != $1.change.currency { return $0.change.currency.code < $1.change.currency.code }
                if $0.change.amount != $1.change.amount { return $0.change.amount > $1.change.amount }
                return $0.category.rawValue < $1.category.rawValue
            }
        }
        try Task.checkCancellation()
        return AssistantAnswer(query: resolved, interval: interval, totals: report.currencies.map(\.current),
                               comparison: query.kind == .comparison ? report : nil, categoryChanges: changes)
    }

    private func merchant(named supplied: String, in snapshot: FinanceSnapshot) throws -> String {
        let requested = supplied.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !requested.isEmpty else { throw AssistantError.unsupportedQuestion }
        let saved = Set(snapshot.transactions.map(\.merchant))
        if saved.contains(supplied) { return supplied }
        if saved.contains(requested) { return requested }
        let matches = saved.filter {
            $0.compare(requested, options: [.caseInsensitive, .diacriticInsensitive],
                       locale: Locale(identifier: "en_US_POSIX")) == .orderedSame
        }
        guard matches.count <= 1 else { throw AssistantError.ambiguousMerchant }
        guard let merchant = matches.first else { throw AssistantError.merchantNotFound }
        return merchant
    }

}
