//
//  EditedTransactionOrderTests.swift
//  FinAITests
//
//  Created by Tommy on 14.12.26.
//

import Foundation
import Testing
@testable import FinAI

struct EditedTransactionOrderTests {
    @Test func movingDatesReordersImmediatelyAndRetainsOriginal() throws {
        let account = Account(id: UUID(), name: "Bank", kind: .bank, currency: .eur)
        let recent = try TestFixtures.transaction(amount: 10, accountID: account.id)
        let old = try TestFixtures.transaction(amount: 5, date: recent.date.addingTimeInterval(-3600), accountID: account.id)

        let locale = Locale(identifier: "en_US")
        var draft = TransactionEditDraft(transaction: old, locale: locale)
        for offset in [3600, 0] {
            draft.date = recent.date.addingTimeInterval(TimeInterval(offset))
            let replacement = try draft.transaction(replacing: old, locale: locale)
            let rows = offset == 0 ? [recent, old].sorted { $0.id.uuidString > $1.id.uuidString } : [recent, old]
            let snapshot = FinanceSnapshot(accounts: [account], transactions: rows)
            let result = try TransactionEditService().replacing(old, with: replacement, in: snapshot)
            let expected = offset == 0 ? [recent.id, old.id].sorted { $0.uuidString < $1.uuidString } : [old.id, recent.id]
            #expect(result.transactions.map(\.id) == expected)
            #expect(result.originals[old.id] == old)
        }
    }
}
