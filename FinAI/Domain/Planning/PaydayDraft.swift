//
//  PaydayDraft.swift
//  FinAI
//
//  Created by Tommy on 31.12.26.
//

import Foundation

/// A temporary plan based exclusively on amounts the user confirms in one currency.
struct PaydayDraft: Equatable, Sendable {
    struct Result: Equatable, Sendable {
        let days: Int
        let reserved: Money
        let remaining: Money
        let daily: Money?
    }

    var payday: Date
    var currencyCode = ""
    var available = ""
    var bills = "0"
    var buffer = "0"

    func calculate(on date: Date, calendar: Calendar, locale: Locale) throws -> Result {
        guard payday.timeIntervalSinceReferenceDate.isFinite, date.timeIntervalSinceReferenceDate.isFinite,
              let start = calendar.ordinality(of: .day, in: .era, for: date),
              let end = calendar.ordinality(of: .day, in: .era, for: payday),
              end > start else { throw ValidationError.invalidSnapshot }
        let days = end - start
        let currency = try Currency(code: currencyCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased())
        var digits: Int32 = 0
        guard CFNumberFormatterGetDecimalInfoForCurrencyCode(currency.code as CFString, &digits, nil)
        else { throw ValidationError.invalidCurrency }

        func money(_ text: String) throws -> Money {
            let value = try LocalizedAmount.parse(text, locale: locale)
            guard value >= 0, value.exponent >= -Int(digits) else { throw ValidationError.invalidAmount }
            return try Money(amount: value, currency: currency)
        }

        let reserved = try money(bills).adding(money(buffer))
        let remaining = try money(available).subtracting(reserved)
        guard remaining.amount >= 0 else {
            return Result(days: days, reserved: reserved, remaining: remaining, daily: nil)
        }
        var amount = remaining.amount
        var divisor = Decimal(days)
        var quotient = Decimal.zero
        let status = NSDecimalDivide(&quotient, &amount, &divisor, .down)
        guard status == .noError || status == .lossOfPrecision else { throw ValidationError.arithmeticFailure }
        var rounded = Decimal.zero
        NSDecimalRound(&rounded, &quotient, Int(digits), .down)
        return try Result(days: days, reserved: reserved, remaining: remaining,
                          daily: Money(amount: rounded, currency: currency))
    }
}
