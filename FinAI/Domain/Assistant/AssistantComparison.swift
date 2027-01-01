//
//  AssistantComparison.swift
//  FinAI
//
//  Created by Tommy on 29.12.26.
//

import Foundation

struct AssistantComparison: Equatable, Sendable {
    struct Entry: Equatable, Sendable {
        let current: Money
        let previous: Money
        let change: Money?
        let changeRatio: Decimal?
        let hasCurrentRecords: Bool
        let hasPreviousRecords: Bool
        var currency: Currency { current.currency }
    }

    let previousInterval: DateInterval
    let currencies: [Entry]
    let categoryChanges: [CategorySpendingChange]

    init(transactions: [Transaction], interval: DateInterval, previous: DateInterval,
         period: AssistantQuery.Period) throws {
        previousInterval = previous
        let service = FinanceSummaryService()
        func totals(_ rows: [Transaction], in range: DateInterval) throws -> [Currency: Money] {
            let summaries = try service.summarize(rows, from: range.start, to: range.end)
            return Dictionary(uniqueKeysWithValues: summaries.map { ($0.currency, $0.netSpending) })
        }

        let currentTotals = try totals(transactions, in: interval)
        let priorTotals = try totals(transactions, in: previous)
        let codes = Set(currentTotals.keys).union(priorTotals.keys)
        currencies = try codes.sorted { $0.code < $1.code }.map { currency in
            let current = currentTotals[currency]
            let prior = priorTotals[currency]
            let amount = current ?? .zero(currency)
            let baseline = prior ?? .zero(currency)
            // Preserve monthly zero-fill. A missing three-month window cannot establish a trend.
            let comparable = period != .previousThreeFullMonths || (current != nil && prior != nil)
            let delta = comparable ? try amount.subtracting(baseline) : nil
            let ratio = try delta.flatMap { try SpendingAnalyticsService.ratio(change: $0.amount, baseline: baseline.amount) }
            return Entry(current: amount, previous: baseline, change: delta, changeRatio: ratio,
                         hasCurrentRecords: current != nil, hasPreviousRecords: prior != nil)
        }

        let comparableCodes = Set(currencies.filter { $0.change != nil }.map(\.currency))
        let rows = transactions.filter {
            $0.date >= previous.start && $0.date < interval.end && comparableCodes.contains($0.money.currency)
        }
        var changes: [CategorySpendingChange] = []
        for (category, group) in Dictionary(grouping: rows, by: \.category) {
            try Task.checkCancellation()
            let recent = try totals(group, in: interval)
            let earlier = try totals(group, in: previous)
            for currency in Set(recent.keys).union(earlier.keys) {
                let current = recent[currency] ?? .zero(currency)
                let prior = earlier[currency] ?? .zero(currency)
                let change = try current.subtracting(prior)
                if change.amount != 0 { changes.append(CategorySpendingChange(category: category, change: change)) }
            }
        }
        categoryChanges = changes.sorted {
            if $0.change.currency != $1.change.currency { return $0.change.currency.code < $1.change.currency.code }
            if $0.change.amount != $1.change.amount { return $0.change.amount > $1.change.amount }
            return $0.category.rawValue < $1.category.rawValue
        }
    }
}
