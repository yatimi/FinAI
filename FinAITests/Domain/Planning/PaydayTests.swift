//
//  PaydayTests.swift
//  FinAI
//
//  Created by Tommy on 31.12.26.
//

import Foundation
import Testing
@testable import FinAI

struct PaydayTests {
    private let locale = Locale(identifier: "en_US")
    private let calendar = TestFixtures.calendar
    private let today = TestFixtures.date

    @Test func spansYearBoundaryAndRoundsDown() throws {
        let start = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 30, hour: 23)))
        let payday = try #require(calendar.date(from: DateComponents(year: 2027, month: 1, day: 2)))
        let draft = PaydayDraft(payday: payday, currencyCode: "EUR", available: "110,00", bills: "85", buffer: "5")
        let result = try draft.calculate(on: start, calendar: calendar, locale: Locale(identifier: "uk_UA"))
        #expect(result.days == 3)
        #expect(result.reserved.amount == 90)
        #expect(result.remaining.amount == 20)
        let daily = try Money(amount: 6.66, currency: .eur)
        #expect(result.daily == daily)
    }

    @Test func daylightSavingAndWholeYen() throws {
        var local = calendar
        local.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let start = try #require(local.date(from: DateComponents(year: 2026, month: 3, day: 28)))
        let payday = try #require(local.date(from: DateComponents(year: 2026, month: 3, day: 31)))
        let draft = PaydayDraft(payday: payday, currencyCode: "JPY", available: "20")
        let result = try draft.calculate(on: start, calendar: local, locale: locale)
        #expect(result.days == 3)
        #expect(result.daily?.amount == 6)
    }

    @Test func distinguishesShortfallFromZero() throws {
        let tomorrow = try #require(calendar.date(byAdding: .day, value: 1, to: today))
        var draft = PaydayDraft(payday: tomorrow, currencyCode: "USD", available: "50", bills: "50", buffer: "2")
        let result = try draft.calculate(on: today, calendar: calendar, locale: locale)
        #expect(result.remaining.amount == -2)
        #expect(result.daily == nil)
        draft.buffer = "0"
        let zero = try draft.calculate(on: today, calendar: calendar, locale: locale)
        #expect(zero.daily == .zero(.usd))
    }

    @Test func rejectsInvalidAmountsDatesAndMissingCurrency() throws {
        var draft = PaydayDraft(payday: today, currencyCode: "EUR", available: "100")
        #expect(throws: ValidationError.invalidSnapshot) { try draft.calculate(on: today, calendar: calendar, locale: locale) }
        draft.payday = try #require(calendar.date(byAdding: .day, value: 1, to: today))
        for value in ["", "-1", "3.456", "20 USD"] {
            draft.bills = value
            #expect(throws: (any Error).self) { try draft.calculate(on: today, calendar: calendar, locale: locale) }
        }
        draft.bills = "0"
        draft.currencyCode = ""
        #expect(throws: ValidationError.invalidCurrency) { try draft.calculate(on: today, calendar: calendar, locale: locale) }
    }
}
