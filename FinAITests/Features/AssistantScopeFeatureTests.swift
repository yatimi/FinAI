//
//  AssistantScopeFeatureTests.swift
//  FinAITests
//
//  Created by Tommy on 30.10.26.
//

import ComposableArchitecture
import Foundation
import Testing
@testable import FinAI

@MainActor
struct AssistantScopeFeatureTests {
    @Test func forecastOfflineUsesEvidenceAndExpiresTomorrow() async throws {
        let calendar = TestFixtures.calendar
        let date = try #require(calendar.date(from: DateComponents(year: 2026, month: 9, day: 5)))
        let account = UUID()
        let rows = try [2, 9, 16].map { days in
            try TestFixtures.transaction(amount: 10, date: #require(calendar.date(byAdding: .day, value: -days, to: date)),
                                         accountID: account)
        }
        let snapshot = FinanceSnapshot(accounts: [], transactions: rows)
        let query = AssistantQuery(kind: .monthForecast)
        let answer = try FinancialAssistant().answer(query, snapshot: snapshot, date: date, calendar: calendar)
        var state = AssistantFeature.State(snapshot: snapshot, referenceDate: date, calendar: calendar)
        state.question = "Сколько у меня ещё спишется до конца месяца?"
        let store = TestStore(initialState: state) { AssistantFeature() } withDependencies: {
            $0.date.now = date
            $0.uuid = .incrementing
            $0.locale = Locale(identifier: "en_US")
            $0.assistantClient.answer = { query, snapshot, date, calendar in
                try FinancialAssistant().answer(query, snapshot: snapshot, date: date, calendar: calendar)
            }
        }
        await store.send(.askTapped) { $0.requestID = UUID(0) }
        await store.receive(.response(UUID(0), .success(answer))) {
            $0.requestID = nil
            $0.answer = answer
            $0.previousQuery = query
            $0.isAnswerPresented = true
        }
        await store.send(.followUp(.lastMonth))
        await store.send(.comparePeriods)
        guard case let .forecast(report) = answer.result else {
            Issue.record("Expected a forecast")
            return
        }
        let id = try #require(report.currencies.first?.upcoming.first?.payment.id)
        let detail = try #require(answer.drilldown(paymentID: id))
        await store.send(.binding(.set(\.isAnswerPresented, false))) { $0.isAnswerPresented = false }
        await store.send(.binding(.set(\.question, "Покажи операции"))) { $0.question = "Покажи операции" }
        await store.send(.askTapped) {
            $0.question = ""
            $0.isAnswerPresented = true
        }
        await store.receive(.showPayment(id)) {
            $0.drilldown = detail
            $0.isDrilldownPresented = true
        }
        #expect(store.state.drilldownTransactions == rows)
        let tomorrow = try #require(calendar.date(byAdding: .day, value: 1, to: date))
        await store.send(.contextUpdated(snapshot, tomorrow, calendar)) {
            $0.referenceDate = tomorrow
            $0.answer = nil
            $0.previousQuery = nil
            $0.isAnswerPresented = false
            $0.drilldown = nil
            $0.isDrilldownPresented = false
        }
    }

    @Test func recurringQuestionsSwitchScopeAndOpenMatchingPaymentsOffline() async throws {
        let calendar = TestFixtures.calendar
        let date = TestFixtures.date
        let snapshot = try DemoData().make(referenceDate: date, calendar: calendar)
        let all = AssistantQuery(kind: .recurringPayments, period: .history)
        let subscriptions = AssistantQuery(kind: .possibleSubscriptions, period: .history)
        let first = try FinancialAssistant().answer(all, snapshot: snapshot, date: date, calendar: calendar)
        let second = try FinancialAssistant().answer(subscriptions, snapshot: snapshot, date: date, calendar: calendar)
        var state = AssistantFeature.State(snapshot: snapshot, referenceDate: date, calendar: calendar)
        state.question = "Какие у меня регулярные платежи?"
        let store = TestStore(initialState: state) { AssistantFeature() } withDependencies: {
            $0.date.now = date
            $0.uuid = .incrementing
            $0.locale = Locale(identifier: "en_US")
            $0.assistantClient.answer = { query, snapshot, date, calendar in
                try FinancialAssistant().answer(query, snapshot: snapshot, date: date, calendar: calendar)
            }
        }
        await store.send(.askTapped) { $0.requestID = UUID(0) }
        await store.receive(.response(UUID(0), .success(first))) {
            $0.requestID = nil
            $0.answer = first
            $0.previousQuery = all
            $0.isAnswerPresented = true
        }
        await store.send(.switchFlowMetric)
        await store.send(.followUp(.lastMonth))
        await store.send(.switchRecurringScope) {
            $0.requestID = UUID(1)
            $0.answer = nil
        }
        await store.receive(.response(UUID(1), .success(second))) {
            $0.requestID = nil
            $0.answer = second
            $0.previousQuery = subscriptions
        }
        guard case let .recurring(payments) = second.result else {
            Issue.record("Expected possible subscriptions")
            return
        }
        #expect(payments.map(\.merchant) == ["Spotify"])
        let payment = try #require(payments.first)
        let evidence = try #require(second.drilldown(paymentID: payment.id))
        await store.send(.showPayment(payment.id)) {
            $0.drilldown = evidence
            $0.isDrilldownPresented = true
        }
        #expect(store.state.drilldownTransactions.map(\.id) == Array(payment.transactionIDs.reversed()))
        let tomorrow = try #require(calendar.date(byAdding: .day, value: 1, to: date))
        await store.send(.contextUpdated(snapshot, tomorrow, calendar)) {
            $0.referenceDate = tomorrow
            $0.answer = nil
            $0.previousQuery = nil
            $0.isAnswerPresented = false
            $0.drilldown = nil
            $0.isDrilldownPresented = false
        }
    }

    @Test func offlineIncomeSwitchesToFlowWithoutLosingPeriod() async throws {
        let calendar = TestFixtures.calendar
        let date = TestFixtures.date
        let snapshot = try DemoData().make(referenceDate: date, calendar: calendar)
        let query = AssistantQuery(kind: .income, period: .lastMonth)
        let flow = AssistantQuery(kind: .cashFlow, period: .lastMonth)
        let first = try FinancialAssistant().answer(query, snapshot: snapshot, date: date, calendar: calendar)
        let second = try FinancialAssistant().answer(flow, snapshot: snapshot, date: date, calendar: calendar)
        var state = AssistantFeature.State(snapshot: snapshot, referenceDate: date, calendar: calendar)
        state.question = "Сколько я заработал за прошлый месяц?"
        let store = TestStore(initialState: state) { AssistantFeature() } withDependencies: {
            $0.date.now = date
            $0.uuid = .incrementing
            $0.locale = Locale(identifier: "en_US")
            $0.assistantClient.answer = { query, snapshot, date, calendar in
                try FinancialAssistant().answer(query, snapshot: snapshot, date: date, calendar: calendar)
            }
        }
        await store.send(.askTapped) { $0.requestID = UUID(0) }
        await store.receive(.response(UUID(0), .success(first))) {
            $0.requestID = nil
            $0.answer = first
            $0.previousQuery = query
            $0.isAnswerPresented = true
        }
        await store.send(.withoutRentTapped)
        await store.send(.merchantChosen("REWE"))
        await store.send(.switchFlowMetric) {
            $0.requestID = UUID(1)
            $0.answer = nil
        }
        await store.receive(.response(UUID(1), .success(second))) {
            $0.requestID = nil
            $0.answer = second
            $0.previousQuery = flow
        }
        let drilldown = try #require(second.drilldown(start: second.interval.start, currency: .usd))
        await store.send(.showTransactions(second.interval.start, .usd)) {
            $0.drilldown = drilldown
            $0.isDrilldownPresented = true
        }
        #expect(store.state.drilldownTransactions.map(\.merchant) == ["Demo hotel"])
    }

    @Test func threeMonthsMerchantAndTransactionsWorkWithoutModel() async throws {
        let calendar = TestFixtures.calendar
        let date = TestFixtures.date
        let snapshot = try DemoData().make(referenceDate: date, calendar: calendar)
        let query = AssistantQuery(kind: .spending, period: .previousThreeFullMonths)
        let first = try FinancialAssistant().answer(query, snapshot: snapshot, date: date, calendar: calendar)
        let filtered = AssistantQuery(kind: .merchant, period: .previousThreeFullMonths, merchant: "REWE")
        let answer = try FinancialAssistant().answer(filtered, snapshot: snapshot, date: date, calendar: calendar)
        var state = AssistantFeature.State(snapshot: snapshot, referenceDate: date, calendar: calendar)
        state.question = "Сколько я потратил за три предыдущих полных месяца?"
        let store = TestStore(initialState: state) { AssistantFeature() } withDependencies: {
            $0.date.now = date
            $0.uuid = .incrementing
            $0.locale = Locale(identifier: "en_US")
            $0.assistantClient.answer = { query, snapshot, date, calendar in
                try FinancialAssistant().answer(query, snapshot: snapshot, date: date, calendar: calendar)
            }
        }
        await store.send(.askTapped) { $0.requestID = UUID(0) }
        await store.receive(.response(UUID(0), .success(first))) {
            $0.requestID = nil
            $0.answer = first
            $0.previousQuery = query
            $0.isAnswerPresented = true
        }
        await store.send(.binding(.set(\.isAnswerPresented, false))) { $0.isAnswerPresented = false }
        await store.send(.binding(.set(\.question, "А в REWE?"))) { $0.question = "А в REWE?" }
        await store.send(.askTapped) {
            $0.requestID = UUID(1)
            $0.answer = nil
        }
        await store.receive(.response(UUID(1), .success(answer))) {
            $0.requestID = nil
            $0.answer = answer
            $0.previousQuery = filtered
            $0.isAnswerPresented = true
        }
        await store.send(.showTransactions(answer.interval.end, .eur))
        await store.send(.showTransactions(answer.interval.start, .usd))
        await store.send(.binding(.set(\.isAnswerPresented, false))) { $0.isAnswerPresented = false }
        await store.send(.binding(.set(\.question, "Покажи операции"))) { $0.question = "Покажи операции" }
        await store.send(.askTapped) {
            $0.question = ""
            $0.isAnswerPresented = true
        }
        await store.receive(.showTransactions(answer.interval.start, .eur)) {
            $0.drilldown = AssistantAnswer.Drilldown(query: filtered, interval: answer.interval, currency: .eur)
            $0.isDrilldownPresented = true
        }
        #expect(store.state.drilldownTransactions.count == 4)
        #expect(store.state.drilldownTransactions.allSatisfy { $0.merchant == "REWE" })
    }

    @Test func compareSelectedMerchantWithMissingEarlierData() async throws {
        let calendar = TestFixtures.calendar
        let date = TestFixtures.date
        let snapshot = try DemoData().make(referenceDate: date, calendar: calendar)
        let query = AssistantQuery(kind: .merchant, period: .previousThreeFullMonths, merchant: "REWE")
        let first = try FinancialAssistant().answer(query, snapshot: snapshot, date: date, calendar: calendar)
        var comparison = query
        comparison.kind = .comparison
        let answer = try FinancialAssistant().answer(comparison, snapshot: snapshot, date: date, calendar: calendar)
        var state = AssistantFeature.State(snapshot: snapshot, referenceDate: date, calendar: calendar)
        state.previousQuery = query
        state.answer = first
        state.isAnswerPresented = true
        let store = TestStore(initialState: state) { AssistantFeature() } withDependencies: {
            $0.date.now = date
            $0.locale = Locale(identifier: "en_US")
            $0.uuid = .incrementing
            $0.assistantClient.answer = { query, snapshot, date, calendar in
                try FinancialAssistant().answer(query, snapshot: snapshot, date: date, calendar: calendar)
            }
        }
        await store.send(.comparePeriods) {
            $0.requestID = UUID(0)
            $0.answer = nil
        }
        await store.receive(.response(UUID(0), .success(answer))) {
            $0.requestID = nil
            $0.answer = answer
            $0.previousQuery = comparison
        }
        let entry = try #require(store.state.answer?.comparison?.currencies.first)
        #expect(entry.hasCurrentRecords)
        #expect(!entry.hasPreviousRecords)
        #expect(entry.changeRatio == nil)
        #expect(entry.change == nil)
        #expect(answer.categoryChanges.isEmpty)
    }

    @Test func recurringResponseFromYesterdayIsDiscardedWithinTheSameMonth() async throws {
        let calendar = TestFixtures.calendar
        let date = TestFixtures.date
        let next = try #require(calendar.date(byAdding: .day, value: 1, to: date))
        var state = AssistantFeature.State(snapshot: .empty, referenceDate: date, calendar: calendar)
        state.requestID = UUID(0)
        let query = AssistantQuery(kind: .possibleSubscriptions, period: .history)
        let answer = try FinancialAssistant().answer(query, snapshot: .empty, date: date, calendar: calendar)
        let store = TestStore(initialState: state) { AssistantFeature() } withDependencies: { $0.date.now = next }
        await store.send(.response(UUID(0), .success(answer))) {
            $0.requestID = nil
            $0.referenceDate = next
        }
    }

    @Test func rolloverDuringARequestDiscardsTheOldPeriod() async throws {
        let date = TestFixtures.date
        let calendar = TestFixtures.calendar
        let next = try #require(calendar.date(byAdding: .month, value: 1, to: date))
        var state = AssistantFeature.State(snapshot: .empty, referenceDate: date, calendar: calendar)
        state.requestID = UUID(0)
        let query = AssistantQuery(kind: .spending, period: .previousThreeFullMonths)
        let answer = try FinancialAssistant().answer(query, snapshot: .empty, date: date, calendar: calendar)
        let store = TestStore(initialState: state) { AssistantFeature() } withDependencies: { $0.date.now = next }
        await store.send(.response(UUID(0), .success(answer)))
        await store.receive(.contextUpdated(.empty, next, calendar)) {
            $0.requestID = nil
            $0.referenceDate = next
        }
    }

    @Test func typedCategoryWorksWithoutCallingInterpreter() async throws {
        var state = AssistantFeature.State(snapshot: .empty, referenceDate: TestFixtures.date, calendar: TestFixtures.calendar)
        state.question = "Сколько потратил на продукты?"
        let query = AssistantQuery(kind: .spending, category: .groceries)
        let answer = try FinancialAssistant().answer(query, snapshot: .empty, date: TestFixtures.date, calendar: TestFixtures.calendar)
        let store = TestStore(initialState: state) { AssistantFeature() } withDependencies: {
            $0.date.now = TestFixtures.date; $0.locale = Locale(identifier: "en_US"); $0.uuid = .constant(UUID(0))
            $0.assistantClient.answer = { received, _, _, _ in #expect(received == query); return answer }
        }
        await store.send(.askTapped) { $0.requestID = UUID(0) }
        await store.receive(.response(UUID(0), .success(answer))) {
            $0.requestID = nil; $0.answer = answer; $0.previousQuery = query; $0.isAnswerPresented = true
        }
    }

    @Test func rentRefinementRequiresSelectionAndDrilldownPreservesEveryFilter() async throws {
        let snapshot = try DemoData().make(referenceDate: TestFixtures.date, calendar: TestFixtures.calendar)
        let merchant = try #require(snapshot.transactions.first { $0.merchant == "Demo rent" }?.merchant)
        let first = AssistantQuery(kind: .spending, category: .groceries)
        var state = AssistantFeature.State(snapshot: snapshot, referenceDate: TestFixtures.date, calendar: TestFixtures.calendar)
        state.previousQuery = first
        state.question = "А без аренды?"
        state.isAnswerPresented = true
        let query = AssistantQuery(kind: .spending, category: .groceries, excludedMerchant: merchant)
        let answer = try FinancialAssistant().answer(query, snapshot: snapshot, date: TestFixtures.date, calendar: TestFixtures.calendar)
        let store = TestStore(initialState: state) { AssistantFeature() } withDependencies: {
            $0.date.now = TestFixtures.date; $0.locale = Locale(identifier: "en_US"); $0.uuid = .constant(UUID(0))
            $0.assistantClient.answer = { received, _, _, _ in #expect(received == query); return answer }
        }
        await store.send(.askTapped) { $0.pendingRentQuery = first; $0.isRentMerchantSelectionPresented = true }
        await store.send(.rentMerchantChosen("Invented merchant"))
        #expect(store.state.previousQuery == first)
        await store.send(.rentMerchantChosen(merchant)) {
            $0.pendingRentQuery = nil; $0.isRentMerchantSelectionPresented = false; $0.requestID = UUID(0)
        }
        await store.receive(.response(UUID(0), .success(answer))) {
            $0.requestID = nil; $0.answer = answer; $0.previousQuery = query
        }
        let currency = try #require(answer.totals.first?.currency)
        await store.send(.showTransactions(answer.interval.start, currency)) {
            $0.drilldown = AssistantAnswer.Drilldown(query: query, interval: answer.interval, currency: currency)
            $0.isDrilldownPresented = true
        }
        #expect(store.state.drilldownTransactions.isEmpty == false)
        #expect(store.state.drilldownTransactions.allSatisfy { $0.category == .groceries && $0.merchant != merchant })
    }

    @Test func rentSelectionCancellationAndMonthChangeDoNotMutateContext() async throws {
        let snapshot = try DemoData().make(referenceDate: TestFixtures.date, calendar: TestFixtures.calendar)
        let query = AssistantQuery(kind: .comparison, category: .groceries)
        var state = AssistantFeature.State(snapshot: snapshot, referenceDate: TestFixtures.date, calendar: TestFixtures.calendar)
        state.previousQuery = query
        let store = TestStore(initialState: state) { AssistantFeature() } withDependencies: { $0.date.now = TestFixtures.date }
        await store.send(.withoutRentTapped) { $0.pendingRentQuery = query; $0.isRentMerchantSelectionPresented = true }
        await store.send(.rentSelectionCancelled) { $0.pendingRentQuery = nil; $0.isRentMerchantSelectionPresented = false }
        #expect(store.state.previousQuery == query)
        await store.send(.withoutRentTapped) { $0.pendingRentQuery = query; $0.isRentMerchantSelectionPresented = true }
        let next = try #require(TestFixtures.calendar.date(byAdding: .month, value: 1, to: TestFixtures.date))
        await store.send(.contextUpdated(snapshot, next, TestFixtures.calendar)) {
            $0.referenceDate = next; $0.previousQuery = nil; $0.pendingRentQuery = nil; $0.isRentMerchantSelectionPresented = false
        }
        await store.send(.rentMerchantChosen("Demo rent"))
    }

    @Test func rentWithoutPreviousAnswerIsRejectedWithoutModel() async {
        var state = AssistantFeature.State(snapshot: .empty, referenceDate: TestFixtures.date, calendar: TestFixtures.calendar)
        state.question = "А без аренды?"
        let store = TestStore(initialState: state) { AssistantFeature() } withDependencies: { $0.date.now = TestFixtures.date }
        await store.send(.askTapped) { $0.failure = .unsupportedQuestion }
    }
}
