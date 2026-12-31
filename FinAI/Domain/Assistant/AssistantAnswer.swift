//
//  AssistantAnswer.swift
//  FinAI
//
//  Created by Tommy on 18.10.26.
//

import Foundation

struct AssistantAnswer: Equatable, Sendable {
    let query: AssistantQuery
    let interval: DateInterval
    let result: Result

    enum Result: Equatable, Sendable {
        case totals([Money])
        case comparison(AssistantComparison)
        case cashFlow([CurrencySummary])
        case recurring([RecurringPayment])
        case forecast(MonthForecast)
    }

    var totals: [Money] {
        switch result {
        case let .totals(values): values
        case let .comparison(report): report.currencies.map(\.current)
        case let .cashFlow(summaries): summaries.map(\.netFlow)
        case .recurring, .forecast: []
        }
    }

    var comparison: AssistantComparison? {
        guard case let .comparison(report) = result else { return nil }
        return report
    }

    var categoryChanges: [CategorySpendingChange] { comparison?.categoryChanges ?? [] }

    struct Drilldown: Equatable, Sendable {
        let query: AssistantQuery
        let interval: DateInterval
        let currency: Currency
        var payment: RecurringPayment?

        func transactions(in snapshot: FinanceSnapshot) -> [Transaction] {
            if let payment {
                let ids = Set(payment.transactionIDs)
                return snapshot.transactions.filter { ids.contains($0.id) }.sorted(by: Transaction.newestFirst)
            }
            return snapshot.transactions.filter { row in
                row.money.currency == currency && row.date >= interval.start && row.date < interval.end
                    && query.includes(row)
            }.sorted(by: Transaction.newestFirst)
        }
    }

    var evidencePayments: [RecurringPayment] {
        switch result {
        case let .recurring(payments): payments
        case let .forecast(report): report.currencies.flatMap(\.upcoming).map(\.payment)
        default: []
        }
    }

    func drilldown(paymentID: RecurringPayment.ID) -> Drilldown? {
        guard let payment = evidencePayments.first(where: { $0.id == paymentID }) else { return nil }
        return Drilldown(query: query, interval: interval, currency: payment.money.currency, payment: payment)
    }

    func drilldown(start: Date, currency: Currency) -> Drilldown? {
        guard totals.contains(where: { $0.currency == currency }) else { return nil }
        if query.period == .previousThreeFullMonths, let comparison {
            guard let entry = comparison.currencies.first(where: { $0.currency == currency }),
                  start == interval.start ? entry.hasCurrentRecords : entry.hasPreviousRecords else { return nil }
        }
        if start == interval.start {
            return Drilldown(query: query, interval: interval, currency: currency)
        }
        guard let comparison, start == comparison.previousInterval.start else { return nil }
        return Drilldown(query: query, interval: comparison.previousInterval, currency: currency)
    }
}
