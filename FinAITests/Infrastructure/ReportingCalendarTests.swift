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
}
