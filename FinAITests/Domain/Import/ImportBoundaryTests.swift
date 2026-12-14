//
//  ImportBoundaryTests.swift
//  FinAITests
//
//  Created by Tommy on 14.12.26.
//

import Foundation
import Testing
@testable import FinAI

struct ImportBoundaryTests {
    @Test func quotedHeaderAndDataPunctuationDoNotSelectTheDelimiter() throws {
        let csv = "\"name,,,value\nlabel\";amount\nshop,,,,,;12.25"
        let document = try CSVParser().parse(csv, name: "Header.csv")
        #expect(document.delimiter == .semicolon)
        #expect(document.headers == ["name,,,value\nlabel", "amount"])
        #expect(document.rows.first?.fields == ["shop,,,,,", "12.25"])
    }

    @Test func leadingCurrencyOrKindColumnsAndZeroCreditAreNotDefaults() throws {
        for csv in [
            "currency,date,amount,description,type\nUSD,2026-03-01,0,Store,refund",
            "type,date,amount,description,currency\nrefund,2026-03-01,0,Store,USD"
        ] {
            let document = try CSVParser().parse(csv, name: "Columns.csv")
            let preview = try CSVImportService().preview(
                document: document, mapping: .suggested(for: document), account: ImportFixtures.account,
                existing: [], timeZone: .gmt
            )
            let row = try #require(preview.candidates.first)
            #expect(row.kind == .refund)
            #expect(row.money == .zero(.usd))
            #expect(row.direction == .credit)
        }
    }

    @Test func whitespaceOnlyDescriptionIsReportedAtItsSourceRow() throws {
        let document = try CSVParser().parse("date,amount,description\n2026-03-01,-5,   ", name: "Blank.csv")
        let preview = try CSVImportService().preview(
            document: document, mapping: .suggested(for: document), account: ImportFixtures.account,
            existing: [], timeZone: .gmt
        )
        #expect(preview.candidates.isEmpty)
        #expect(preview.issues == [.init(rowNumber: 2, error: .missingDescription)])
    }

    @Test func batchCannotAttachDemoOrOtherAccountRowsToAnImport() throws {
        let valid = try ImportFixtures.batch()
        let demo = try TestFixtures.transaction(amount: 5, accountID: valid.account.id)
        let preview = try ImportFixtures.preview()
        let other = try #require(preview.candidates.first).transaction(accountID: UUID())
        for row in [demo, other] {
            let batch = ImportBatch(id: UUID(), sourceName: valid.sourceName, importedAt: TestFixtures.date,
                                    account: valid.account, transactions: [row], rowNumbers: [2], replacingDemo: false)
            #expect(throws: ImportError.emptySelection) { try batch.validate() }
        }
    }

    @Test func mappingRejectsInvalidIndexesBeforeReadingAnyRows() throws {
        var mapping = CSVMapping(dateColumn: 0, amountColumn: 1, descriptionColumn: 2)
        try mapping.validate(columnCount: 3)
        for column in [-2, 3, 4] {
            var invalid = mapping
            invalid.kindColumn = column
            #expect(throws: ImportError.invalidMapping) { try invalid.validate(columnCount: 3) }
            invalid = mapping
            invalid.currencyColumn = column
            #expect(throws: ImportError.invalidMapping) { try invalid.validate(columnCount: 3) }
            invalid = mapping
            invalid.amountColumn = column
            #expect(throws: ImportError.invalidMapping) { try invalid.validate(columnCount: 3) }
        }
        mapping.amountColumn = 3
        #expect(throws: ImportError.invalidMapping) { try mapping.validate(columnCount: 3) }
        mapping.amountColumn = 1
        mapping.currencyCode = "ZZZ"
        #expect(throws: ValidationError.invalidCurrency) { try mapping.validate(columnCount: 3) }
        mapping.currencyColumn = 3
        try mapping.validate(columnCount: 4)
    }

    @Test func physicalLineEndingsAndEmptyColumnsDoNotLoseRows() throws {
        let csv = "A;B;C\r\"\";\"a;b\" ;\"two\"\"quotes\"\r\r;;\r\"line\rbreak\";end;"
        let document = try CSVParser().parse(csv, name: "Synthetic.csv")
        #expect(document.rows.map(\.fields) == [["", "a;b", "two\"quotes"], ["", "", ""], ["line\nbreak", "end", ""]])
        #expect(document.rows.map(\.number) == [2, 4, 5])
        for bad in ["a\"b", "\"a\" \"b\"", "\"a\"tail", "\"unterminated"] {
            #expect(throws: ImportError.malformedCSV) {
                try CSVParser().parse("A;B\n\(bad);value", name: "Invalid.csv", delimiter: .semicolon)
            }
        }
    }

    @Test func acceptsExactColumnFieldAndRowLimits() throws {
        let header = Array(repeating: "A", count: CSVParser.maximumColumns).joined(separator: ",")
        let field = String(repeating: "é", count: CSVParser.maximumFieldLength / 2)
        let rows = Array(repeating: "x", count: CSVParser.maximumRows - 1).joined(separator: "\n")
        let document = try CSVParser().parse("\(header)\n\(field)\n\(rows)", name: "Limits.csv")
        #expect(document.headers.count == CSVParser.maximumColumns)
        #expect(document.rows.count == CSVParser.maximumRows)
        #expect(document.rows.first?.fields.first == field)
        #expect(throws: ImportError.fieldTooLong) {
            try CSVParser().parse("A\n\(field)x", name: "Long.csv")
        }
    }

    @Test func rowValidationPreservesProvenanceAndDoesNotGuessInvalidAmounts() throws {
        let csv = """
         Date , Merchant , Amount , Currency , Type
         2026-03-01 , Store ,-0.000000000000000001, eur , EXPENSE
        2026-03-01,Store,-0.0000000000000000001,EUR,expense
        2026-03-01,Store,10,EUR,expense
        2026-03-01,Store,-10,EUR,refund
        2026-03-01,Store,-10,EUR,income
        2026-03-01,Store,10,EUR,unknown
        """
        let document = try CSVParser().parse(csv, name: "Rows.csv")
        let preview = try CSVImportService().preview(
            document: document, mapping: .suggested(for: document), account: ImportFixtures.account,
            existing: [], timeZone: .gmt
        )
        #expect(preview.candidates.map(\.rowNumber) == [2, 7])
        let first = try #require(preview.candidates.first)
        #expect(first.description == " Store ")
        #expect(first.money.amount == Decimal(string: "0.000000000000000001"))
        #expect(first.money.currency == .eur)
        #expect(first.kind == .expense)
        #expect(preview.candidates.last?.kind == .unknown)
        #expect(preview.issues.map(\.error) == [.invalidAmount, .inconsistentDirection, .inconsistentDirection, .inconsistentDirection])
    }

    @Test func statementIdentityMustMatchAcrossPages() throws {
        let first = StatementFixtures.page("Kontostand am 31.08.2026 100,00", number: 1, total: 2)
        let last = StatementFixtures.page("Kontostand am 30.09.2026 100,00", number: 2, total: 2)
        let parser = SparkasseStatementParser()
        let valid = try parser.parse(pages: [first, last], name: "Synthetic.pdf")
        #expect(valid.entries.isEmpty)
        for page in [last.replacingOccurrences(of: "DE00", with: "DE11"),
                     last.replacingOccurrences(of: "1/2026", with: "2/2026")] {
            #expect(throws: ImportError.unsupportedStatement) {
                try parser.parse(pages: [first, page], name: "Mixed.pdf")
            }
        }
    }

    @Test(arguments: ["Basis-Lastschr.einlös", "Kartenzahlung", "dig. Karte", "Entgeltabrechnung"])
    func statementDebitLabelsDoNotTurnCreditsIntoExpenses(operation: String) throws {
        let body = """
        Kontostand am 31.08.2026 100,00
        01.09.2026\(operation) -5,00
        Store
        30.09.2026\(operation) 5,00
        Return
        Kontostand am 30.09.2026 100,00
        """
        let page = StatementFixtures.page(body)
        let parser = SparkasseStatementParser()
        let document = try parser.parse(pages: [page], name: "Labels.pdf")
        #expect(document.entries.map(\.kind) == [.expense, .unknown])
        #expect(document.entries.map(\.payeeDescription) == ["Store", "Return"])
        let invalid = page.replacingOccurrences(of: "01.09.2026", with: "31.08.2026")
        #expect(throws: ImportError.malformedStatement) {
            try parser.parse(pages: [invalid], name: "Boundary.pdf")
        }
    }
}
