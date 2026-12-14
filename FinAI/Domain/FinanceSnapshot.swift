//
//  FinanceSnapshot.swift
//  FinAI
//
//  Created by Tommy on 26.09.26.
//

import Foundation

struct FinanceSnapshot: Equatable, Sendable {
    var accounts: [Account]
    var transactions: [Transaction]

    /// Values before the first saved correction; absent entries use the current transaction.
    var originals: [UUID: Transaction] = [:]

    var originalTransactions: [Transaction] { transactions.map { originals[$0.id] ?? $0 } }

    static let empty = Self(accounts: [], transactions: [])

    func validate() throws {
        let accountIDs = Set(accounts.map(\.id))
        guard accountIDs.count == accounts.count else { throw ValidationError.invalidSnapshot }
        var seen = Set<UUID>()
        for transaction in transactions {
            guard seen.insert(transaction.id).inserted, accountIDs.contains(transaction.accountID) else {
                throw ValidationError.invalidSnapshot
            }
            if let original = originals[transaction.id] {
                guard original.id == transaction.id, original.source == transaction.source,
                      original.rawDescription == transaction.rawDescription,
                      accountIDs.contains(original.accountID) else { throw ValidationError.invalidSnapshot }
            }
        }
        guard originals.keys.allSatisfy(seen.contains) else { throw ValidationError.invalidSnapshot }
    }
}
