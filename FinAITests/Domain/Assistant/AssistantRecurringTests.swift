//
//  AssistantRecurringTests.swift
//  FinAI
//
//  Created by Tommy on 29.12.26.
//

import Foundation
import Testing
@testable import FinAI

struct AssistantRecurringTests {
    private let calendar = TestFixtures.calendar
    private let date = TestFixtures.date
    private let recurring = AssistantQuery(kind: .recurringPayments, period: .history)
    private let subscriptions = AssistantQuery(kind: .possibleSubscriptions, period: .history)

    @Test func subscriptionsAreASubsetAndEvidenceIsExact() throws {
        let account = UUID()
        func row(_ weeks: Int, _ amount: Decimal, _ category: FinAI.Category = .subscriptions,
                 currency: Currency = .eur) throws -> Transaction {
            let day = try #require(calendar.date(byAdding: .day, value: weeks * 7, to: date))
            return try Transaction(id: UUID(), accountID: account, date: day, merchant: "Store",
                                   rawDescription: "Synthetic", money: Money(amount: amount, currency: currency),
                                   direction: .debit, kind: .expense, category: category, source: .demo)
        }
        let matching = try [row(-2, 10), row(-1, 10), row(0, 10)]
        let other = try [row(-2, 10, currency: .usd), row(-1, 10, .shopping, currency: .usd),
                         row(0, 10, currency: .usd), row(1, 10), row(0, 35)]
        let stale = try [row(-9, 20), row(-8, 20), row(-7, 20)]
        let snapshot = FinanceSnapshot(accounts: [], transactions: other + stale + matching)
        let service = FinancialAssistant()
        let all = try service.answer(recurring, snapshot: snapshot, date: date, calendar: calendar)
        let filtered = try service.answer(subscriptions, snapshot: snapshot, date: date, calendar: calendar)
        guard case let .recurring(groups) = all.result, case let .recurring(candidates) = filtered.result else {
            Issue.record("Expected recurring payment lists")
            return
        }
        #expect(groups.count == 3)
        #expect(candidates.count == 2)
        #expect(candidates == groups.filter(\.isSubscriptionCandidate))
        #expect(candidates.map(\.isStale) == [false, true])
        #expect(filtered.totals.isEmpty)
        let usd = try #require(groups.first { $0.money.currency == .usd })
        #expect(filtered.drilldown(paymentID: usd.id) == nil)
        let active = try #require(candidates.first)
        let evidence = try #require(filtered.drilldown(paymentID: active.id))
        #expect(evidence.transactions(in: snapshot) == Array(matching.reversed()))
        #expect(active.cadence == .weekly)
        #expect(active.lastDate == date)
    }

    @Test func insufficientHistoryAndUnsupportedScopes() throws {
        let snapshot = FinanceSnapshot(accounts: [], transactions: [try TestFixtures.transaction(amount: 30)])
        let service = FinancialAssistant()
        for query in [recurring, subscriptions] {
            let answer = try service.answer(query, snapshot: snapshot, date: date, calendar: calendar)
            #expect(answer.result == .recurring([]))
            for text in ["And last month?", "А доход?", "And at REWE?", "And the previous three full months?"] {
                #expect(throws: AssistantError.unsupportedQuestion) { try AssistantFollowUp().resolve(text, previous: query) }
            }
        }
        for query in [AssistantQuery(kind: .recurringPayments, period: .lastMonth),
                      .init(kind: .possibleSubscriptions, period: .history, merchant: "Store"),
                      .init(kind: .spending, period: .history)] {
            #expect(throws: AssistantError.unsupportedQuestion) {
                try service.answer(query, snapshot: snapshot, date: date, calendar: calendar)
            }
        }
    }

    @Test func distinguishSubscriptionsFromCategorySpending() throws {
        let parser = AssistantRecurringQuestion()
        #expect(try parser.resolve("Какие у меня регулярные платежи?", previous: nil) == recurring)
        #expect(try parser.resolve("А подписки?", previous: recurring) == subscriptions)
        #expect(try parser.resolve("What subscriptions do I have?", previous: nil) == subscriptions)
        #expect(throws: AssistantError.unsupportedQuestion) { try parser.resolve("Only subscriptions", previous: nil) }
        let spending = "How much did I spend on subscriptions?"
        #expect(try parser.resolve(spending, previous: nil) == nil)
        #expect(AssistantCategoryQuestion().resolve(spending) == .init(kind: .spending, category: .subscriptions))
        for text in ["Show active subscriptions", "Recurring payments in USD", "Cancel my subscriptions"] {
            #expect(try parser.resolve(text, previous: nil) == nil)
        }
    }
}
