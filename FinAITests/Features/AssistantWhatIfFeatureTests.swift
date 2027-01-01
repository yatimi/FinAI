//
//  AssistantWhatIfFeatureTests.swift
//  FinAI
//
//  Created by Tommy on 31.12.26.
//

import ComposableArchitecture
import Foundation
import Testing
@testable import FinAI

@MainActor
struct AssistantWhatIfFeatureTests {
    private let date = TestFixtures.date
    private let calendar = TestFixtures.calendar
    private let locale = Locale(identifier: "en_US")

    @Test func rentIncreaseUsesForecastAndLeavesRecordsUntouched() async throws {
        let snapshot = try DemoData().make(referenceDate: date, calendar: calendar)
        let query = AssistantQuery(kind: .monthForecast)
        let answer = try FinancialAssistant().answer(query, snapshot: snapshot, date: date, calendar: calendar)
        let report = try MonthForecastService().forecast(snapshot.transactions, on: date, calendar: calendar)
        let draft = WhatIfDraft(amount: "200", currencyCode: "EUR")
        let expected = try WhatIfPlanningService().simulate(draft.scenario(locale: locale), forecast: report)
        var state = AssistantFeature.State(snapshot: snapshot, referenceDate: date, calendar: calendar)
        state.question = "Что будет, если аренда вырастет на 200 €?"
        let store = TestStore(initialState: state) { AssistantFeature() } withDependencies: {
            $0.date.now = date
            $0.locale = locale
            $0.uuid = .incrementing
            $0.assistantClient.answer = { query, snapshot, date, calendar in
                try FinancialAssistant().answer(query, snapshot: snapshot, date: date, calendar: calendar)
            }
        }
        await store.send(.askTapped) {
            $0.requestID = UUID(0)
            $0.pendingScenario = draft
        }
        await store.receive(.response(UUID(0), .success(answer))) {
            $0.answer = answer
            $0.previousQuery = query
            $0.requestID = nil
            $0.pendingScenario = nil
            $0.scenario = ForecastFeature.State(report: report, scenarioDraft: draft, locale: locale)
        }
        await store.receive(.scenario(.presented(.simulateTapped))) {
            $0.scenario?.scenarioResult = expected
        }
        #expect(store.state.scenario?.scenarioResult?.netFlowChange.amount == -200)
        await store.send(.scenario(.presented(.simulateTapped)))
        #expect(store.state.snapshot == snapshot)
        await store.send(.scenario(.dismiss)) { $0.scenario = nil }
        await store.send(.openScenario) {
            $0.scenario = ForecastFeature.State(report: report, scenarioDraft: WhatIfDraft(currencyCode: "EUR"), locale: locale)
        }
        let tomorrow = try #require(calendar.date(byAdding: .day, value: 1, to: date))
        await store.send(.contextUpdated(snapshot, tomorrow, calendar)) {
            $0.referenceDate = tomorrow
            $0.answer = nil
            $0.previousQuery = nil
            $0.scenario = nil
        }
        #expect(store.state.scenario == nil)
    }

    @Test func unavailableCurrencyCannotFallBackToAnotherCurrency() async throws {
        let snapshot = try DemoData().make(referenceDate: date, calendar: calendar)
        let query = AssistantQuery(kind: .monthForecast)
        var state = AssistantFeature.State(snapshot: snapshot, referenceDate: date, calendar: calendar)
        state.previousQuery = query
        state.answer = try FinancialAssistant().answer(query, snapshot: snapshot, date: date, calendar: calendar)
        state.question = "What if I spend 500 UAH?"
        let store = TestStore(initialState: state) { AssistantFeature() } withDependencies: {
            $0.date.now = date
            $0.locale = locale
        }
        await store.send(.askTapped) { $0.failure = .scenarioCurrencyUnavailable }
        #expect(store.state.scenario == nil)
    }

    @Test func malformedQuestionNeverCallsTheInterpreterOrCalculates() async {
        var state = AssistantFeature.State(snapshot: .empty, referenceDate: date, calendar: calendar)
        state.question = "What if I spend 500?"
        let store = TestStore(initialState: state) { AssistantFeature() } withDependencies: {
            $0.locale = locale
        }
        await store.send(.askTapped) { $0.failure = .invalidScenario }
    }

    @Test func cancelDiscardsDraftAndIgnoresLateForecast() async throws {
        var state = AssistantFeature.State(snapshot: .empty, referenceDate: date, calendar: calendar)
        state.requestID = UUID(0)
        state.pendingScenario = WhatIfDraft(amount: "500", currencyCode: "EUR")
        let store = TestStore(initialState: state) { AssistantFeature() }
        await store.send(.cancelTapped) {
            $0.requestID = nil
            $0.pendingScenario = nil
        }
        let answer = try FinancialAssistant().answer(.init(kind: .monthForecast), snapshot: .empty, date: date, calendar: calendar)
        await store.send(.response(UUID(0), .success(answer)))
    }
}
