//
//  AssistantPeriodTests.swift
//  FinAI
//
//  Created by Tommy on 29.12.26.
//

import Foundation
import Testing
@testable import FinAI

struct AssistantPeriodTests {
    private let calendar = TestFixtures.calendar
    private let period = AssistantQuery.Period.previousThreeFullMonths

    @Test func totalsAndMerchantRowsAgreeAcrossCalendarBoundaries() throws {
        let now = try date(2026, 12, 28)
        let start = try date(2026, 9, 1)
        let end = try date(2026, 12, 1)
        func row(_ merchant: String, _ amount: Decimal, _ kind: Transaction.Kind = .expense,
                 currency: Currency = .eur, category: FinAI.Category = .groceries, on day: Date) throws -> Transaction {
            try Transaction(id: UUID(), accountID: UUID(), date: day, merchant: merchant, rawDescription: "Synthetic",
                            money: Money(amount: amount, currency: currency), direction: kind == .refund || kind == .income ? .credit : .debit,
                            kind: kind, category: category, source: .demo)
        }
        let purchase = try row("REWE", 100, on: start)
        let refund = try row("REWE", 15, .refund, on: end.addingTimeInterval(-1))
        let usd = try row("REWE", 10, currency: .usd, on: start)
        let rows = try [purchase, refund, usd, row("Other", 20, on: start),
                        row("REWE", 50, .transfer, on: start), row("REWE", 500, .income, on: start),
                        row("REWE", 200, on: start.addingTimeInterval(-1)), row("REWE", 300, on: end)]
        let snapshot = FinanceSnapshot(accounts: [], transactions: rows)
        let service = FinancialAssistant()
        let query = AssistantQuery(kind: .spending, period: period)
        let answer = try service.answer(query, snapshot: snapshot, date: now, calendar: calendar)
        #expect(answer.interval == DateInterval(start: start, end: end))
        #expect(answer.totals == (try [Money(amount: 105, currency: .eur), Money(amount: 10, currency: .usd)]))
        #expect(answer.comparison == nil)
        #expect(answer.drilldown(start: end, currency: .eur) == nil)
        let followUp = try #require(try AssistantFollowUp().resolve("А в rewe?", previous: answer.query))
        let filtered = try service.answer(followUp, snapshot: snapshot, date: now, calendar: calendar)
        #expect(filtered.query.merchant == "REWE")
        #expect(filtered.interval == answer.interval)
        #expect(filtered.totals == (try [Money(amount: 85, currency: .eur), Money(amount: 10, currency: .usd)]))
        #expect(filtered.drilldown(start: start, currency: .eur)?.transactions(in: snapshot) == [refund, purchase])
        #expect(filtered.drilldown(start: start, currency: .usd)?.transactions(in: snapshot) == [usd])
        let shopping = try row("REWE", 30, category: .shopping, on: start)
        let mixed = FinanceSnapshot(accounts: [], transactions: rows + [shopping])
        let scoped = AssistantQuery(kind: .spending, period: period, category: .groceries, excludedMerchant: "Other")
        let groceries = try service.answer(scoped, snapshot: mixed, date: now, calendar: calendar)
        #expect(groceries.totals == filtered.totals)
        let narrowed = try AssistantFollowUp().applying(merchant: "REWE", to: groceries.query)
        let result = try service.answer(narrowed, snapshot: mixed, date: now, calendar: calendar)
        #expect(result.totals == filtered.totals)
        #expect(result.drilldown(start: start, currency: .eur)?.transactions(in: mixed) == [refund, purchase])

        for result in [answer, filtered] {
            for total in result.totals {
                let drilldown = try #require(result.drilldown(start: start, currency: total.currency))
                let sum = try drilldown.transactions(in: snapshot).reduce(Money.zero(total.currency)) { sum, row in
                    row.kind == .refund ? try sum.subtracting(row.money) : try sum.adding(row.money)
                }
                #expect(sum == total)
            }
        }
    }

    @Test func januaryLeapDayAndMissingMidnightUseReportingCalendar() throws {
        let january = try period.interval(on: date(2026, 1, 23), calendar: calendar)
        #expect(january.start == (try date(2025, 10, 1)))
        #expect(january.end == (try date(2026, 1, 1)))
        let leap = try TestFixtures.transaction(amount: 3, kind: .refund, date: date(2024, 2, 29))
        let answer = try FinancialAssistant().answer(.init(kind: .spending, period: period),
            snapshot: .init(accounts: [], transactions: [leap]), date: date(2024, 3, 5), calendar: calendar)
        #expect(answer.totals.first?.amount == -3)
        var local = calendar
        local.timeZone = try #require(TimeZone(identifier: "America/Asuncion"))
        let october = try #require(local.date(from: DateComponents(year: 2023, month: 10, day: 1, hour: 12)))
        let interval = try period.interval(on: october, calendar: local)
        #expect(local.component(.hour, from: interval.end) == 1)
        #expect(local.component(.hour, from: interval.start) == 0)
    }

    @Test func emptyDataAndConflictingScopes() throws {
        let service = FinancialAssistant()
        let answer = try service.answer(.init(kind: .spending, period: period), snapshot: .empty,
                                        date: TestFixtures.date, calendar: calendar)
        #expect(answer.totals.isEmpty)
        #expect(answer.drilldown(start: answer.interval.start, currency: .eur) == nil)
        let empty = try service.answer(.init(kind: .comparison, period: period), snapshot: .empty,
                                       date: TestFixtures.date, calendar: calendar)
        #expect(empty.comparison?.currencies.isEmpty == true)
        let previous = AssistantQuery(kind: .spending, period: period, category: .groceries, excludedMerchant: "Rent")
        let follow = try #require(try AssistantFollowUp().resolve("And at REWE?", previous: previous))
        #expect(follow == .init(kind: .merchant, period: period, merchant: "REWE", category: .groceries, excludedMerchant: "Rent"))
        #expect(throws: AssistantError.unsupportedQuestion) { try AssistantFollowUp().resolve("А в REWE?", previous: nil) }
        #expect(throws: AssistantError.unsupportedQuestion) { try AssistantFollowUp().resolve("А в Rent?", previous: previous) }
    }

    @Test(arguments: ["How much did I spend in the previous three full months?",
                      "Скільки я витратив за три попередні повні місяці?", "Сколько я потратил за три предыдущих полных месяца?"])
    func explicitPeriodsWorkOffline(_ question: String) throws {
        #expect(try AssistantPeriodQuestion().resolve(question) == .init(kind: .spending, period: period))
    }

    @Test(arguments: ["Spending last three months", "Витрати за останні три місяці", "Сколько за последние 3 месяца?"])
    func ambiguousPeriodsAreRejected(_ question: String) {
        #expect(throws: AssistantError.unsupportedQuestion) { try AssistantPeriodQuestion().resolve(question) }
    }

    @Test(arguments: ["Compare spending over the previous three full months",
                      "Порівняй витрати за три попередні повні місяці",
                      "Сравни расходы за три предыдущих полных месяца"])
    func compareExplicitPeriodsOffline(_ question: String) throws {
        #expect(try AssistantPeriodQuestion().resolve(question) == .init(kind: .comparison, period: period))
    }

    @Test func comparisonFollowUpKeepsFiltersAndRequiresThreeMonths() throws {
        let previous = AssistantQuery(kind: .merchant, period: period, merchant: "REWE", category: .groceries, excludedMerchant: "Rent")
        let question = "Сравни с предыдущими тремя месяцами"
        var expected = previous
        expected.kind = .comparison
        #expect(try AssistantFollowUp().resolve(question, previous: previous) == expected)
        #expect(throws: AssistantError.unsupportedQuestion) {
            try AssistantFollowUp().resolve(question, previous: .init(kind: .spending))
        }
    }

    @Test func missingCurrencyHistoryDiffersFromARecordedZero() throws {
        let now = try date(2026, 12, 12)
        let earlier = try date(2026, 6, 1)
        let recent = try date(2026, 9, 1)
        let rows = try [TestFixtures.transaction(amount: 50, currency: .usd, date: earlier),
                        TestFixtures.transaction(amount: 10, date: earlier),
                        TestFixtures.transaction(amount: 10, kind: .refund, date: earlier),
                        TestFixtures.transaction(amount: 20, date: recent)]
        let answer = try FinancialAssistant().answer(.init(kind: .comparison, period: period),
            snapshot: .init(accounts: [], transactions: rows), date: now, calendar: calendar)
        let report = try #require(answer.comparison)
        let usd = try #require(report.currencies.first { $0.currency == .usd })
        #expect(usd.change == nil)
        #expect(usd.changeRatio == nil)
        #expect(answer.drilldown(start: recent, currency: .usd) == nil)
        #expect(answer.drilldown(start: earlier, currency: .usd) != nil)
        let eur = try #require(report.currencies.first { $0.currency == .eur })
        #expect(eur.change?.amount == 20)
        #expect(eur.changeRatio == nil)
        #expect(answer.categoryChanges.map(\.change.currency) == [.eur])
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: year, month: month, day: day)))
    }
}
