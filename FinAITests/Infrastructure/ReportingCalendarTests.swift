//
//  ReportingCalendarTests.swift
//  FinAITests
//
//  Created by Tommy on 13.12.26.
//

import Foundation
import Testing
@testable import FinAI

struct ReportingCalendarTests {
    @Test func travelPreservesFirstDayOfMonthAndSummerBookings() throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let berlin = try #require(TimeZone(identifier: "Europe/Berlin"))
        let la = try #require(TimeZone(identifier: "America/Los_Angeles"))
        let home = ReportingCalendar.load(defaults: defaults, deviceZone: berlin)
        let away = ReportingCalendar.load(defaults: defaults, deviceZone: la)
        for month in [3, 7] {
            let date = try ImportValueParser().date("01.0\(month).2026", format: .dotted, timeZone: home.timeZone)
            #expect(away.component(.month, from: date) == month)
            #expect(away.component(.day, from: date) == 1)
            #expect(away.startOfDay(for: date) == date)
        }
    }

    @Test func travelPreservesCrossSourceDuplicatesAndMonthlyPlanning() throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let berlin = try #require(TimeZone(identifier: "Europe/Berlin"))
        let home = ReportingCalendar.load(defaults: defaults, deviceZone: berlin)
        let account = Account(id: UUID(), name: "Bank", kind: .bank, currency: .eur)
        let csv = try CSVParser().parse(
            "date,description,amount,currency,type\n2026-03-01,REWE,-10,EUR,expense", name: "March.csv"
        )
        let preview = try CSVImportService().preview(
            document: csv, mapping: .suggested(for: csv), account: account, existing: [], timeZone: home.timeZone
        )
        let row = try #require(preview.candidates.first).transaction(accountID: account.id)
        let away = ReportingCalendar.load(defaults: defaults, deviceZone: try #require(TimeZone(identifier: "America/New_York")))
        let statement = StatementDocument(name: "March.pdf", currency: .eur, entries: [
            .init(number: 2, bookingDate: "01.03.2026", signedAmount: -10, description: "REWE",
                  payeeDescription: "REWE", kind: .expense)
        ])
        let repeated = try ImportPreviewService().preview(
            statement: statement, account: account, existing: [row], timeZone: away.timeZone
        )
        #expect(repeated.candidates.first?.duplicateMatches.first?.reason == .exact)
        let march = try #require(away.date(from: DateComponents(year: 2026, month: 3, day: 15)))
        let found = TransactionSearchService().search([row], query: TransactionQuery(period: .thisMonth), now: march, calendar: away)
        #expect(found == [row])
        let target = try Money(amount: 50, currency: .eur)
        let budget = CategoryBudget(id: UUID(), category: row.category, limit: target)
        let progress = try BudgetPlanningService().progress(for: budget, transactions: [row], on: march, calendar: away)
        #expect(progress.spent == row.money)
        let february = try #require(away.date(byAdding: .month, value: -1, to: march))
        let goal = SavingsGoal(id: UUID(), name: "Trip", target: target, saved: .zero(.eur), deadline: row.date)
        #expect(try GoalPlanningService().plan(for: goal, on: february, calendar: away).contributionMonths == 2)
    }
}
