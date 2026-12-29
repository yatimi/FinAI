//
//  AssistantQuery.swift
//  FinAI
//
//  Created by Tommy on 18.10.26.
//

import Foundation

struct AssistantQuery: Equatable, Sendable {
    enum Kind: Sendable { case spending, comparison, merchant }
    enum Period: Sendable {
        case thisMonth, lastMonth, previousThreeFullMonths

        func interval(on date: Date, calendar: Calendar) throws -> DateInterval {
            guard let current = calendar.dateInterval(of: .month, for: date) else {
                throw AssistantError.calculationFailed
            }
            if self == .thisMonth { return current }
            let count = self == .lastMonth ? 1 : 3
            guard let anchor = calendar.date(byAdding: .month, value: -count, to: current.start),
                  let first = calendar.dateInterval(of: .month, for: anchor), first.start < current.start else {
                throw AssistantError.calculationFailed
            }
            return DateInterval(start: first.start, end: current.start)
        }
    }

    var kind: Kind
    var period: Period = .thisMonth
    var merchant: String?
    var category: Category?
    var excludedMerchant: String?

    func includes(_ row: Transaction) -> Bool {
        (row.kind == .expense || row.kind == .refund)
            && (merchant == nil || row.merchant == merchant)
            && (category == nil || row.category == category)
            && row.merchant != excludedMerchant
    }
}
