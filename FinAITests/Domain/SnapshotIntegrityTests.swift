//
//  SnapshotIntegrityTests.swift
//  FinAITests
//
//  Created by Tommy on 13.12.26.
//

import Foundation
import Testing
@testable import FinAI

struct SnapshotIntegrityTests {
    @Test func duplicateAccountIdentityIsInvalidEvenWithNoTransactions() {
        let account = Account(id: UUID(), name: "Test", kind: .bank, currency: .eur)
        let snapshot = FinanceSnapshot(accounts: [account, account], transactions: [])
        #expect(throws: ValidationError.invalidSnapshot) { try snapshot.validate() }
    }

    @Test func originalsMustBelongToUniqueTransactions() throws {
        let account = Account(id: UUID(), name: "Test", kind: .bank, currency: .eur)
        let row = try TestFixtures.transaction(amount: 10, accountID: account.id)
        let other = try TestFixtures.transaction(amount: 20, accountID: account.id)
        var snapshot = FinanceSnapshot(accounts: [account], transactions: [row], originals: [row.id: row])
        try snapshot.validate()
        snapshot.originals[other.id] = other
        #expect(throws: ValidationError.invalidSnapshot) { try snapshot.validate() }
        snapshot.originals = [row.id: other]
        #expect(throws: ValidationError.invalidSnapshot) { try snapshot.validate() }
        snapshot.originals = [:]
        snapshot.transactions.append(row)
        #expect(throws: ValidationError.invalidSnapshot) { try snapshot.validate() }
    }
}
