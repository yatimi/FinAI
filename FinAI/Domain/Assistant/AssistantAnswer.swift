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
    let totals: [Money]
    let comparison: AssistantComparison?
    var categoryChanges: [CategorySpendingChange] { comparison?.categoryChanges ?? [] }

    struct Drilldown: Equatable, Sendable {
        let query: AssistantQuery
        let interval: DateInterval
        let currency: Currency

        func transactions(in snapshot: FinanceSnapshot) -> [Transaction] {
            snapshot.transactions.filter { row in
                row.money.currency == currency && row.date >= interval.start && row.date < interval.end
                    && query.includes(row)
            }.sorted(by: Transaction.newestFirst)
        }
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
