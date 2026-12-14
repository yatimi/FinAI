//
//  LocalizedAmount.swift
//  FinAI
//
//  Created by Tommy on 13.12.26.
//

import Foundation

enum LocalizedAmount {
    static func text(_ value: Decimal, locale: Locale) -> String {
        NSDecimalNumber(decimal: value).stringValue.replacingOccurrences(of: ".", with: locale.decimalSeparator ?? ".")
    }

    static func parse(_ text: String, locale: Locale) throws -> Decimal {
        let decimal = locale.decimalSeparator ?? "."
        var normalized = ""
        for character in text {
            if character.isWholeNumber, character.unicodeScalars.count == 1,
               character.unicodeScalars.first?.properties.numericType == .decimal,
               let digit = character.wholeNumberValue {
                normalized += String(digit)
            } else if String(character) == decimal {
                normalized += "."
            } else if String(character) == locale.groupingSeparator {
                normalized += ","
            } else if character == "." || character == "," {
                throw ImportError.invalidAmount
            } else {
                normalized.append(character)
            }
        }
        return try ImportValueParser().amount(normalized, separator: .dot)
    }
}
