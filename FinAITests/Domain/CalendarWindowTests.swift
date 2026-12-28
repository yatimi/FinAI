//
//  CalendarWindowTests.swift
//  FinAITests
//
//  Created by Tommy on 14.12.26.
//

import Foundation
import Testing
@testable import FinAI

struct CalendarWindowTests {
    @Test func missingMidnightKeepsSearchAndDuplicateWindowsAligned() throws {
        var calendar = TestFixtures.calendar
        calendar.timeZone = try #require(TimeZone(identifier: "America/Santiago"))
        let day = try #require(calendar.date(from: DateComponents(year: 2024, month: 9, day: 8, hour: 12)))
        let next = try #require(calendar.date(from: DateComponents(year: 2024, month: 9, day: 9)))
        let account = UUID()
        let today = try TestFixtures.transaction(amount: 10, date: day, accountID: account)
        let tomorrow = try TestFixtures.transaction(amount: 10, date: next, accountID: account)
        let query = TransactionQuery(period: .custom, startDate: day, endDate: day)
        let results = TransactionSearchService().search([today, tomorrow], query: query, now: day, calendar: calendar)
        #expect(results == [today])
        for (row, saved) in [(today, tomorrow), (tomorrow, today)] {
            let item = ImportCandidate(id: row.id, rowNumber: 2, date: row.date, description: row.rawDescription,
                                       money: row.money, direction: row.direction, merchant: row.merchant,
                                       kind: row.kind, category: row.category)
            let reviewed = try DuplicateDetectionService().review(
                [item], accountID: account, existing: [saved], calendar: calendar
            )
            #expect(reviewed.first?.duplicateMatches.first?.reason == .nearbyDate)
        }
    }

    @Test func forecastHistoryStartsAtPreviousCalendarMonth() throws {
        var calendar = TestFixtures.calendar
        calendar.timeZone = try #require(TimeZone(identifier: "America/Asuncion"))
        let october = try #require(calendar.date(from: DateComponents(year: 2023, month: 10, day: 12)))
        let september = try #require(calendar.date(from: DateComponents(year: 2023, month: 9, day: 1)))
        let report = try MonthForecastService().forecast([], on: october, calendar: calendar)
        #expect(report.basisMonth == september)
    }
}
