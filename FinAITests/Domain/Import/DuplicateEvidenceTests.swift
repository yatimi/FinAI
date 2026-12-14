//
//  DuplicateEvidenceTests.swift
//  FinAITests
//
//  Created by Tommy on 13.12.26.
//

import Foundation
import Testing
@testable import FinAI

struct DuplicateEvidenceTests {
    private let accountID = UUID()

    @Test func exactComparisonTrimsBothSidesWithoutChangingTheEvidence() throws {
        let saved = try row(2, "  REWE Berlin ").transaction(accountID: accountID)
        let result = try review([row(3, "\tREWE Berlin\n")], saved: [saved])
        let evidence = try #require(result.first?.duplicateMatches.first)
        #expect(evidence.reason == .exact)
        #expect(evidence.description == saved.rawDescription)
    }

    @Test func savedUnknownKindDoesNotOverrideExplicitKind() throws {
        let saved = try row(2, "REWE Berlin", kind: .unknown).transaction(accountID: accountID)
        let result = try review([row(3, "REWE-BERLIN")], saved: [saved])
        #expect(result.first?.duplicateMatches.first?.reason == .similarDescription)
        #expect(result.first?.kind == .expense)
    }

    @Test func fourOfFiveSharedTokensMeetTheSimilarityThreshold() throws {
        let saved = try row(2, "REWE Berlin Mitte Markt West").transaction(accountID: accountID)
        let inside = try review([row(3, "REWE Berlin Mitte Markt East")], saved: [saved])
        let outside = try review([row(3, "REWE Berlin Mitte Shop East")], saved: [saved])
        #expect(inside.first?.duplicateMatches.first?.reason == .similarDescription)
        #expect(outside.first?.duplicateMatches.isEmpty == true)
    }

    @Test func threeSharedTokensQualifyAndEqualReasonsSortByDate() throws {
        let saved = try row(2, "REWE Berlin Mitte").transaction(accountID: accountID)
        let similar = try review([row(3, "REWE Berlin Mitte West")], saved: [saved])
        #expect(similar.first?.duplicateMatches.first?.reason == .similarDescription)

        let yesterday = TestFixtures.date.addingTimeInterval(-86_400)
        let tomorrow = TestFixtures.date.addingTimeInterval(86_400)
        let rows = try [row(2, "REWE", date: tomorrow), row(3, "REWE", date: yesterday), row(4, "REWE")]
        let reviewed = try review(rows, saved: [])
        #expect(reviewed.last?.duplicateMatches.map(\.source) == [.importRow(3), .importRow(2)])
    }

    @Test func exactMatchOutranksEarlierNearbyEvidence() throws {
        let yesterday = TestFixtures.date.addingTimeInterval(-86_400)
        let rows = try [row(2, "REWE", date: yesterday), row(3, "REWE"), row(4, "REWE")]
        let reviewed = try review(rows, saved: [])
        #expect(reviewed.last?.duplicateMatches.map(\.reason) == [.exact, .nearbyDate])
        #expect(reviewed.last?.duplicateMatches.map(\.source) == [.importRow(3), .importRow(2)])
    }

    @Test func savedMatchesPrecedeImportedRowsEvenWhenEvidenceIsCapped() throws {
        let saved = try row(2, "REWE").transaction(accountID: accountID)
        let candidates = try (2...6).map { try row($0, "REWE") }
        let result = try review(candidates, saved: [saved])
        #expect(result.last?.duplicateMatches.map(\.source) == [
            .savedTransaction(saved.id), .importRow(2), .importRow(3)
        ])
    }

    @Test func cancelledReviewStopsWhileIndexingSavedRowsEvenWithNoCandidates() async throws {
        let saved = try row(2, "REWE").transaction(accountID: accountID)
        let task = Task {
            while !Task.isCancelled { await Task.yield() }
            return try review([], saved: [saved])
        }
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
    }

    private func review(_ rows: [ImportCandidate], saved: [Transaction]) throws -> [ImportCandidate] {
        try DuplicateDetectionService().review(
            rows, accountID: accountID, existing: saved, calendar: TestFixtures.calendar
        )
    }

    private func row(_ number: Int, _ text: String, kind: Transaction.Kind = .expense, date: Date = TestFixtures.date) throws -> ImportCandidate {
        ImportCandidate(
            id: UUID(), rowNumber: number, date: date, description: text,
            money: try Money(amount: 10, currency: .eur), direction: .debit,
            merchant: "REWE", kind: kind, category: .groceries
        )
    }
}
