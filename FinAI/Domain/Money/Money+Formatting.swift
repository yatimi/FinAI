//
//  Money+Formatting.swift
//  FinAI
//
//  Created by Tommy on 13.12.26.
//

import Foundation

extension Money {
    func displayStyle(locale: Locale) -> Decimal.FormatStyle.Currency {
        let style = Decimal.FormatStyle.Currency(code: currency.code, locale: locale)
        guard amount.exponent < 0 else { return style }
        var digits: Int32 = 0
        guard CFNumberFormatterGetDecimalInfoForCurrencyCode(currency.code as CFString, &digits, nil),
              -amount.exponent > Int(digits) else { return style }
        return style.precision(.fractionLength(-amount.exponent))
    }
}
