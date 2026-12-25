//
//  PostImportReloadTests.swift
//  FinAITests
//
//  Created by Tommy on 13.12.26.
//

import ComposableArchitecture
import Foundation
import Testing
@testable import FinAI

@MainActor
struct PostImportReloadTests {
    @Test func loadedEmptySnapshotAllowsBudgets() async throws {
        var state = AppFeature.State()
        state.overview = try FinanceOverview.make(snapshot: .empty, date: TestFixtures.date, calendar: TestFixtures.calendar)
        let store = TestStore(initialState: state) { AppFeature() }
        await store.send(.budgetsTapped) { $0.budgets = BudgetsFeature.State(transactions: []) }
    }

    @Test func failedReloadCannotExposeReplacedRowsAndRetryRecovers() async throws {
        let row = try TestFixtures.transaction(amount: 50, accountID: ImportFixtures.account.id)
        let old = FinanceSnapshot(accounts: [ImportFixtures.account], transactions: [row])
        let date = TestFixtures.date
        let calendar = TestFixtures.calendar
        var state = AppFeature.State()
        state.overview = try FinanceOverview.make(snapshot: old, date: date, calendar: calendar)
        state.transactions.update(snapshot: old, date: date, calendar: calendar)
        state.analytics.update(snapshot: old, date: date, calendar: calendar)
        state.plan.transactions = [row]
        state.importFlow = ImportFeature.State(snapshot: old, newAccountID: UUID())
        let store = TestStore(initialState: state) { AppFeature() } withDependencies: {
            $0.date.now = date
            $0.calendar = calendar
            $0.financeClient.load = { _, _ in throw ValidationError.invalidSnapshot }
        }
        await store.send(.importFlow(.presented(.delegate(.didImport)))) {
            $0.importFlow = nil
            $0.overview = nil
            $0.transactions = TransactionsFeature.State()
            $0.analytics = AnalyticsFeature.State()
            $0.plan.transactions = nil
            $0.selectedTab = .transactions
            $0.isLoading = true
        }
        await store.receive(.response(.failure(.loading))) {
            $0.isLoading = false
            $0.failure = .loading
        }
        await store.send(.budgetsTapped)
        await store.send(.addBudgetTapped)
        await store.send(.budgetTapped(UUID()))
        await store.send(.assistantTapped)
        await store.send(.importTapped)
        await store.send(.transactions(.editTapped(row.id)))
        let batch = try ImportFixtures.batch()
        let snapshot = FinanceSnapshot(accounts: [batch.account], transactions: batch.transactions)
        let updated = try FinanceOverview.make(snapshot: snapshot, date: date, calendar: calendar)
        store.dependencies.financeClient.load = { _, _ in updated }
        await store.send(.refresh) {
            $0.failure = nil
            $0.isLoading = true
        }
        await store.receive(.response(.success(updated))) {
            $0.isLoading = false
            $0.overview = updated
            $0.transactions.update(snapshot: snapshot, date: date, calendar: calendar)
        }
        await store.send(.budgetsTapped) {
            $0.budgets = BudgetsFeature.State(transactions: snapshot.transactions)
        }
    }
}
