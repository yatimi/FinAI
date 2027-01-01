//
//  AssistantFlowTests.swift
//  FinAI
//
//  Created by Tommy on 29.12.26.
//

import Foundation
import Testing
@testable import FinAI

struct AssistantFlowTests {
    private let calendar = TestFixtures.calendar
    private let now = TestFixtures.date

    @Test(arguments: [AssistantQuery.Period.thisMonth, .lastMonth, .previousThreeFullMonths])
    func incomeAndFlowReconcileWithMatchingRows(_ period: AssistantQuery.Period) throws {
        let interval = try period.interval(on: now, calendar: calendar)
        let first = interval.start
        let last = interval.end.addingTimeInterval(-1)
        let income = try TestFixtures.transaction(amount: 100, kind: .income, date: first)
        let expense = try TestFixtures.transaction(amount: 140, date: first)
        let refund = try TestFixtures.transaction(amount: 15, kind: .refund, date: last)
        let usd = try TestFixtures.transaction(amount: 10, currency: .usd, kind: .income, date: last)
        let rows = try [income, expense, refund, usd,
                        TestFixtures.transaction(amount: 999, kind: .transfer, date: first),
                        TestFixtures.transaction(amount: 999, kind: .adjustment, date: first),
                        TestFixtures.transaction(amount: 999, kind: .unknown, date: first),
                        TestFixtures.transaction(amount: 999, kind: .income, date: first.addingTimeInterval(-1)),
                        TestFixtures.transaction(amount: 999, kind: .income, date: interval.end)]
        let snapshot = FinanceSnapshot(accounts: [], transactions: rows)
        let service = FinancialAssistant()
        let earnings = try service.answer(.init(kind: .income, period: period), snapshot: snapshot, date: now, calendar: calendar)
        let flow = try service.answer(.init(kind: .cashFlow, period: period), snapshot: snapshot, date: now, calendar: calendar)
        #expect(earnings.totals == [income.money, usd.money])
        #expect(flow.totals == (try [Money(amount: -25, currency: .eur), usd.money]))
        #expect(earnings.drilldown(start: first, currency: .eur)?.transactions(in: snapshot) == [income])
        #expect(flow.drilldown(start: first, currency: .usd)?.transactions(in: snapshot) == [usd])
        let eur = try #require(flow.drilldown(start: first, currency: .eur))
        #expect(Set(eur.transactions(in: snapshot).map(\.id)) == Set([income.id, expense.id, refund.id]))
        guard case let .cashFlow(summaries) = flow.result else {
            Issue.record("Expected cash flow components")
            return
        }
        let summary = try #require(summaries.first { $0.currency == .eur })
        #expect(summary.income == income.money)
        #expect(summary.expenses == expense.money)
        #expect(summary.refunds == refund.money)
        #expect(summary.netFlow == flow.totals.first)
    }

    @Test func refundsAloneArePositiveFlowAndNeverIncome() throws {
        let refund = try TestFixtures.transaction(amount: 9, kind: .refund)
        let transfer = try TestFixtures.transaction(amount: 30, currency: .usd, kind: .transfer)
        let snapshot = FinanceSnapshot(accounts: [], transactions: [refund, transfer])
        let service = FinancialAssistant()
        let income = try service.answer(.init(kind: .income), snapshot: snapshot, date: now, calendar: calendar)
        let flow = try service.answer(.init(kind: .cashFlow), snapshot: snapshot, date: now, calendar: calendar)
        #expect(income.totals.isEmpty)
        #expect(flow.totals == [refund.money])
        #expect(flow.drilldown(start: flow.interval.start, currency: .usd) == nil)
    }

    @Test(arguments: [AssistantQuery.Kind.income, .cashFlow])
    func rejectSpendingFiltersAndComparisons(_ kind: AssistantQuery.Kind) throws {
        let query = AssistantQuery(kind: kind, period: .previousThreeFullMonths)
        let answer = try FinancialAssistant().answer(query, snapshot: .empty, date: now, calendar: calendar)
        #expect(answer.totals.isEmpty)
        for invalid in [AssistantQuery(kind: kind, merchant: "Shop"), .init(kind: kind, category: .groceries),
                        .init(kind: kind, excludedMerchant: "Rent")] {
            #expect(throws: AssistantError.unsupportedQuestion) {
                try FinancialAssistant().answer(invalid, snapshot: .empty, date: now, calendar: calendar)
            }
        }
        for question in ["And at REWE?", "Compare with the preceding three months"] {
            #expect(throws: AssistantError.unsupportedQuestion) { try AssistantFollowUp().resolve(question, previous: query) }
        }
    }

    @Test func offlinePhrasesPreserveTheRequestedScope() throws {
        let parser = AssistantFlowQuestion()
        #expect(parser.resolve("How much did I earn this month?") == .init(kind: .income))
        #expect(parser.resolve("Сколько я заработал за прошлый месяц?") == .init(kind: .income, period: .lastMonth))
        let flow = AssistantQuery(kind: .cashFlow, period: .previousThreeFullMonths)
        #expect(parser.resolve("Грошовий потік за три попередні повні місяці") == flow)
        let income = try #require(try AssistantFollowUp().resolve("А доход?", previous: flow))
        #expect(income == .init(kind: .income, period: .previousThreeFullMonths))
        #expect(try AssistantFollowUp().resolve("And cash flow?", previous: income) == flow)
        for text in ["Income from salary", "Income last month in USD", "Cash flow last three months",
                     "Income and expenses", "Доход за год", "Грошовий потік за вчора"] {
            #expect(parser.resolve(text) == nil)
        }
    }
}
