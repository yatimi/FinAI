//
//  AssistantPaydayTests.swift
//  FinAI
//
//  Created by Tommy on 31.12.26.
//

import ComposableArchitecture
import Foundation
import Testing
@testable import FinAI

@MainActor
struct AssistantPaydayTests {
    private let date = TestFixtures.date
    private let calendar = TestFixtures.calendar
    private let locale = Locale(identifier: "en_US")

    @Test(arguments: ["How much can I spend until payday?", "Бюджет до зарплати", "Сколько я могу тратить до зарплаты?"])
    func asksForConfirmationOffline(question: String) async throws {
        let tomorrow = try #require(calendar.dateInterval(of: .day, for: date)?.end)
        let snapshot = try DemoData().make(referenceDate: date, calendar: calendar)
        var state = AssistantFeature.State(snapshot: snapshot, referenceDate: date, calendar: calendar)
        state.question = question
        let store = TestStore(initialState: state) { AssistantFeature() } withDependencies: {
            $0.date.now = date
        }
        await store.send(.askTapped)
        await store.receive(.openPayday) {
            $0.payday = PaydayFeature.State(calendar: calendar, tomorrow: tomorrow, draft: PaydayDraft(payday: tomorrow))
        }
        await store.send(.contextUpdated(snapshot, tomorrow, calendar)) {
            $0.referenceDate = tomorrow
            $0.payday = nil
        }
        #expect(store.state.snapshot == snapshot)
    }

    @Test func requiresCurrencyAndInvalidatesResultOnEdit() async throws {
        let tomorrow = try #require(calendar.dateInterval(of: .day, for: date)?.end)
        var draft = PaydayDraft(payday: tomorrow, available: "120", bills: "20")
        let state = PaydayFeature.State(calendar: calendar, tomorrow: tomorrow, draft: draft)
        let store = TestStore(initialState: state) { PaydayFeature() } withDependencies: {
            $0.date.now = date
            $0.locale = locale
        }
        await store.send(.calculateTapped) { $0.invalid = true }
        draft.currencyCode = "eur"
        await store.send(.binding(.set(\.draft, draft))) {
            $0.draft = draft
            $0.invalid = false
        }
        let expected = try draft.calculate(on: date, calendar: calendar, locale: locale)
        await store.send(.calculateTapped) { $0.result = expected }
        #expect(store.state.result?.daily?.amount == 100)
        await store.send(.binding(.set(\.draft, draft)))
        draft.available = "60"
        await store.send(.binding(.set(\.draft, draft))) {
            $0.draft = draft
            $0.result = nil
        }
    }
}
