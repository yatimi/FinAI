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
        if !query.kind.isSpending {
            guard query.merchant == nil, query.category == nil, query.excludedMerchant == nil else {
                throw AssistantError.unsupportedQuestion
            }
        }
        if query.kind == .monthForecast {
            guard query.period == .thisMonth else { throw AssistantError.unsupportedQuestion }
            let interval = try query.period.interval(on: date, calendar: calendar)
            let report = try MonthForecastService().forecast(snapshot.transactions, on: date, calendar: calendar)
            try Task.checkCancellation()
            return AssistantAnswer(query: query, interval: interval, result: .forecast(report))
        }
        if query.kind.isRecurring {
            guard query.period == .history else { throw AssistantError.unsupportedQuestion }
            let detected = RecurringPaymentService().detect(snapshot.transactions, date: date, calendar: calendar)
            try Task.checkCancellation()
            let payments = query.kind == .possibleSubscriptions ? detected.filter(\.isSubscriptionCandidate) : detected
            let history = DateInterval(start: payments.map(\.firstDate).min() ?? date, end: date)
            return AssistantAnswer(query: query, interval: history, result: .recurring(payments))
        }
        var resolved = query
        if let category = query.category {
            guard AssistantCategoryVocabulary.categories.contains(category) else {
                throw AssistantError.unsupportedQuestion
            }
        }
        if query.kind == .merchant || (query.kind == .comparison && query.merchant != nil) {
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
        if query.kind == .comparison {
            let period: AssistantQuery.Period = query.period == .previousThreeFullMonths ? .previousThreeFullMonths : .lastMonth
            let previous = try period.interval(on: interval.start, calendar: calendar)
            let comparison = try AssistantComparison(transactions: transactions, interval: interval,
                                                     previous: previous, period: query.period)
            try Task.checkCancellation()
            return AssistantAnswer(query: resolved, interval: interval, result: .comparison(comparison))
        }
        let result: AssistantAnswer.Result
        if query.kind.isSpending && query.period != .previousThreeFullMonths {
            let report = try SpendingAnalyticsService().analyze(transactions, date: interval.start, calendar: calendar)
            result = .totals(report.currencies.map(\.current))
        } else {
            let summaries = try FinanceSummaryService().summarize(transactions, from: interval.start, to: interval.end)
            switch query.kind {
            case .recurringPayments, .possibleSubscriptions, .monthForecast: throw AssistantError.unsupportedQuestion
            case .income: result = .totals(summaries.map(\.income))
            case .cashFlow: result = .cashFlow(summaries)
            case .spending, .merchant, .comparison: result = .totals(summaries.map(\.netSpending))
            }
        }
        try Task.checkCancellation()
        return AssistantAnswer(query: resolved, interval: interval, result: result)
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
