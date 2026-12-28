//
//  ImportCandidate.swift
//  FinAI
//
//  Created by Tommy on 26.09.26.
//

import Foundation

struct ImportCandidate: Identifiable, Equatable, Sendable {
    let id: UUID
    let rowNumber: Int
    let date: Date
    let description: String
    let money: Money
    let direction: Transaction.Direction
    var merchant: String
    var kind: Transaction.Kind
    var category: Category
    var duplicateMatches: [ImportDuplicateMatch] = []
    var reviewedCategories: [Transaction.Kind: Category] = [:]
    var isPossibleDuplicate: Bool { !duplicateMatches.isEmpty }

    var allowedKinds: [Transaction.Kind] {
        direction == .debit ? [.expense, .transfer, .adjustment, .unknown] : [.income, .refund, .transfer, .adjustment, .unknown]
    }

    mutating func changeKind(to newKind: Transaction.Kind, rules: [MerchantRule]) {
        guard newKind != kind, allowedKinds.contains(newKind) else { return }
        reviewedCategories[kind] = category
        kind = newKind
        if let reviewed = reviewedCategories[newKind] {
            category = reviewed
        } else {
            let classifier = TransactionClassificationService(rules: rules)
            category = classifier.suggest(description: description, kind: newKind, fallback: merchant).category
        }
    }

    func transaction(accountID: UUID) throws -> Transaction {
        let merchant = merchant.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !merchant.isEmpty else { throw ImportError.missingMerchant }
        return try Transaction(
            id: id, accountID: accountID, date: date, merchant: merchant,
            rawDescription: description, money: money, direction: direction, kind: kind,
            category: category, source: .imported
        )
    }
}
