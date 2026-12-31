//
//  AssistantFeature.swift
//  FinAI
//
//  Created by Tommy on 18.10.26.
//

import ComposableArchitecture
import Foundation

@Reducer
struct AssistantFeature {
    private enum CancelID { case question }

    @ObservableState
    struct State: Equatable {
        var snapshot: FinanceSnapshot
        var referenceDate: Date
        var calendar: Calendar
        var question = ""
        var availability = AssistantAvailability.notReady
        var requestID: UUID?
        var answer: AssistantAnswer?
        var previousQuery: AssistantQuery?
        var pendingScenario: WhatIfDraft?
        @Presents var payday: PaydayFeature.State?
        @Presents var scenario: ForecastFeature.State?
        var pendingRentQuery: AssistantQuery?
        var isRentMerchantSelectionPresented = false
        var isAnswerPresented = false
        var failure: AssistantError?
        var drilldown: AssistantAnswer.Drilldown?
        var isDrilldownPresented = false
        @Presents var detail: TransactionDetailFeature.State?

        func isCurrent(on date: Date) -> Bool {
            let unit: Calendar.Component = payday != nil || previousQuery?.kind.usesReportingDay == true ? .day : .month
            return calendar.isDate(date, equalTo: referenceDate, toGranularity: unit)
        }

        mutating func clearContext() {
            requestID = nil
            answer = nil
            previousQuery = nil
            pendingRentQuery = nil
            pendingScenario = nil
            payday = nil
            scenario = nil
            isRentMerchantSelectionPresented = false
            isAnswerPresented = false
            failure = nil
            drilldown = nil
            isDrilldownPresented = false
        }

        var isLoading: Bool { requestID != nil }
        var merchants: [String] { Set(snapshot.transactions.map(\.merchant).filter { !$0.isEmpty }).sorted() }
        var drilldownTransactions: [Transaction] { drilldown?.transactions(in: snapshot) ?? [] }
    }

    enum Action: BindableAction, Equatable {
        case binding(BindingAction<State>)
        case task, askTapped, cancelTapped, clearTapped, closeTapped
        case suggested(AssistantQuery)
        case openPayday
        case payday(PresentationAction<PaydayFeature.Action>)
        case openScenario
        case scenario(PresentationAction<ForecastFeature.Action>)
        case followUp(AssistantQuery.Period)
        case merchantChosen(String)
        case comparePeriods, switchFlowMetric, switchRecurringScope
        case showPayment(RecurringPayment.ID)
        case withoutRentTapped, rentSelectionCancelled, removeExclusionTapped
        case rentMerchantChosen(String)
        case response(UUID, Result<AssistantAnswer, AssistantError>)
        case contextUpdated(FinanceSnapshot, Date, Calendar)
        case showTransactions(Date, Currency)
        case transactionTapped(UUID)
        case detail(PresentationAction<TransactionDetailFeature.Action>)
        case delegate(Delegate)
        enum Delegate: Equatable { case didUpdate(FinanceOverview) }
    }

    @Dependency(\.assistantClient) var client
    @Dependency(\.date.now) var now
    @Dependency(\.locale) var locale
    @Dependency(\.uuid) var uuid
    @Dependency(\.dismiss) var dismiss

    var body: some ReducerOf<Self> {
        BindingReducer()
        Reduce { state, action in
            switch action {
            case .task:
                state.availability = client.availability(locale)
                if !state.isCurrent(on: now) {
                    return .send(.contextUpdated(state.snapshot, now, state.calendar))
                }
                return .none
            case .openPayday:
                let date = now
                guard let tomorrow = state.calendar.dateInterval(of: .day, for: date)?.end else {
                    state.failure = .calculationFailed
                    return .none
                }
                state.clearContext()
                state.referenceDate = date
                state.payday = PaydayFeature.State(calendar: state.calendar, tomorrow: tomorrow,
                                                   draft: PaydayDraft(payday: tomorrow))
                return .cancel(id: CancelID.question)
            case .askTapped:
                let question = state.question.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !question.isEmpty, question.count <= 1_000 else {
                    state.failure = .unsupportedQuestion
                    return .none
                }
                if AssistantPaydayQuestion().matches(question) { return .send(.openPayday) }
                do {
                    if let draft = try AssistantWhatIfQuestion().resolve(question, locale: locale) {
                        return openScenario(&state, draft: draft)
                    }
                    let previous = state.isCurrent(on: now)
                        ? state.previousQuery : nil
                    if AssistantFollowUp().requestsTransactions(question) {
                        guard let previous, let answer = state.answer, answer.query == previous, !state.isLoading else {
                            throw AssistantError.unsupportedQuestion
                        }
                        let paymentIDs = Set(answer.evidencePayments.map(\.id))
                        if case .forecast = answer.result, paymentIDs.isEmpty {
                            throw AssistantError.unsupportedQuestion
                        }
                        state.question = ""
                        state.failure = nil
                        state.isAnswerPresented = true
                        if paymentIDs.count == 1, let id = paymentIDs.first {
                            return .send(.showPayment(id))
                        }
                        // With multiple currencies or a comparison, let the user pick a total.
                        if answer.comparison == nil, answer.totals.count == 1, let total = answer.totals.first {
                            return .send(.showTransactions(answer.interval.start, total.currency))
                        }
                        return .none
                    }
                    if AssistantFollowUp().isRentRefinement(question) {
                        guard let previous, previous.kind.isSpending, !state.isLoading else { throw AssistantError.unsupportedQuestion }
                        return chooseRentMerchant(&state, query: previous)
                    }
                    let query = try AssistantForecastQuestion().resolve(question)
                        ?? AssistantRecurringQuestion().resolve(question, previous: previous)
                        ?? AssistantFollowUp().resolve(question, previous: previous)
                        ?? AssistantPeriodQuestion().resolve(question)
                        ?? AssistantFlowQuestion().resolve(question)
                        ?? AssistantCategoryQuestion().resolve(question)
                    return start(&state, query: query, question: question)
                } catch {
                    state.failure = error as? AssistantError ?? .unsupportedQuestion
                    return .none
                }
            case .openScenario:
                return openScenario(&state, draft: WhatIfDraft())
            case .withoutRentTapped:
                guard !state.isLoading, let previous = state.previousQuery, previous.kind.isSpending,
                      state.calendar.isDate(now, equalTo: state.referenceDate, toGranularity: .month) else { return .none }
                return chooseRentMerchant(&state, query: previous)
            case .rentSelectionCancelled:
                state.pendingRentQuery = nil
                state.isRentMerchantSelectionPresented = false
                return .none
            case let .rentMerchantChosen(merchant):
                guard var query = state.pendingRentQuery, state.merchants.contains(merchant), !state.isLoading,
                      state.calendar.isDate(now, equalTo: state.referenceDate, toGranularity: .month) else { return .none }
                query.excludedMerchant = merchant
                return start(&state, query: query, question: "", preservingPresentation: true)
            case .removeExclusionTapped:
                guard !state.isLoading, var query = state.previousQuery, query.excludedMerchant != nil,
                      state.calendar.isDate(now, equalTo: state.referenceDate, toGranularity: .month) else { return .none }
                query.excludedMerchant = nil
                return start(&state, query: query, question: "", preservingPresentation: true)
            case .switchRecurringScope:
                guard !state.isLoading, let kind = state.answer?.query.kind, kind.isRecurring else { return .none }
                let next: AssistantQuery.Kind = kind == .recurringPayments ? .possibleSubscriptions : .recurringPayments
                return start(&state, query: .init(kind: next, period: .history), question: "", preservingPresentation: true)
            case .switchFlowMetric:
                guard !state.isLoading, let query = state.answer?.query, query.kind.isFlow,
                      state.calendar.isDate(now, equalTo: state.referenceDate, toGranularity: .month) else { return .none }
                let next = AssistantQuery(kind: query.kind == .income ? .cashFlow : .income, period: query.period)
                return start(&state, query: next, question: "", preservingPresentation: true)
            case .comparePeriods:
                guard !state.isLoading, var query = state.answer?.query, query.kind.isSpending,
                      query.period == .previousThreeFullMonths,
                      state.calendar.isDate(now, equalTo: state.referenceDate, toGranularity: .month) else { return .none }
                query.kind = .comparison
                return start(&state, query: query, question: "", preservingPresentation: true)
            case let .merchantChosen(merchant):
                guard !state.isLoading, let previous = state.previousQuery, state.merchants.contains(merchant),
                      state.calendar.isDate(now, equalTo: state.referenceDate, toGranularity: .month),
                      let query = try? AssistantFollowUp().applying(merchant: merchant, to: previous) else { return .none }
                return start(&state, query: query, question: "", preservingPresentation: true)
            case let .followUp(period):
                guard !state.isLoading, let previous = state.previousQuery, !previous.kind.usesReportingDay, period != .history,
                      state.calendar.isDate(now, equalTo: state.referenceDate, toGranularity: .month) else {
                    return .none
                }
                state.question = ""
                return start(&state, query: AssistantFollowUp().applying(period, to: previous), question: "",
                             preservingPresentation: true)
            case let .suggested(query):
                state.question = ""
                return start(&state, query: query, question: "")
            case let .response(id, result):
                guard state.requestID == id else { return .none }
                guard state.calendar.isDate(now, equalTo: state.referenceDate, toGranularity: .month) else {
                    return .send(.contextUpdated(state.snapshot, now, state.calendar))
                }
                if case let .success(answer) = result, answer.query.kind.usesReportingDay,
                   !state.calendar.isDate(now, inSameDayAs: state.referenceDate) {
                    state.referenceDate = now
                    state.clearContext()
                    return .none
                }
                state.requestID = nil
                let pending = state.pendingScenario
                state.pendingScenario = nil
                switch result {
                case let .success(answer):
                    state.answer = answer
                    state.previousQuery = answer.query
                    if let pending, case let .forecast(report) = answer.result {
                        return presentScenario(&state, report: report, draft: pending)
                    }
                    state.isAnswerPresented = true
                case let .failure(error):
                    state.failure = error
                    state.isAnswerPresented = false
                    if error == .modelUnavailable { state.availability = client.availability(locale) }
                }
                return .none
            case .cancelTapped:
                state.pendingScenario = nil
                state.requestID = nil
                state.isAnswerPresented = false
                return .cancel(id: CancelID.question)
            case .clearTapped:
                state.question = ""
                state.clearContext()
                return .cancel(id: CancelID.question)
            case let .contextUpdated(snapshot, date, calendar):
                guard snapshot != state.snapshot || state.calendar != calendar
                    || !state.isCurrent(on: date) else { return .none }
                state.snapshot = snapshot
                state.referenceDate = date
                state.calendar = calendar
                state.clearContext()
                return .cancel(id: CancelID.question)
            case let .showPayment(id):
                guard let drilldown = state.answer?.drilldown(paymentID: id), state.isCurrent(on: now) else { return .none }
                state.drilldown = drilldown
                state.isDrilldownPresented = true
                return .none
            case let .showTransactions(start, currency):
                guard let drilldown = state.answer?.drilldown(start: start, currency: currency),
                      state.calendar.isDate(now, equalTo: state.referenceDate, toGranularity: .month) else { return .none }
                state.drilldown = drilldown
                state.isDrilldownPresented = true
                return .none
            case let .transactionTapped(id):
                guard let transaction = state.drilldownTransactions.first(where: { $0.id == id }),
                      let account = state.snapshot.accounts.first(where: { $0.id == transaction.accountID }) else { return .none }
                state.detail = TransactionDetailFeature.State(transaction: transaction, accountName: account.name,
                                                            accounts: state.snapshot.accounts, original: state.snapshot.originals[id])
                return .none
            case let .detail(.presented(.delegate(.didUpdate(overview)))):
                return .send(.delegate(.didUpdate(overview)))
            case .closeTapped:
                return .run { _ in await dismiss() }
            case .binding, .detail, .scenario, .payday, .delegate:
                return .none
            }
        }
        .ifLet(\.$detail, action: \.detail) { TransactionDetailFeature() }
        .ifLet(\.$payday, action: \.payday) { PaydayFeature() }
        .ifLet(\.$scenario, action: \.scenario) { ForecastFeature() }
    }

    private func openScenario(_ state: inout State, draft: WhatIfDraft) -> Effect<Action> {
        if case let .forecast(report) = state.answer?.result, state.isCurrent(on: now) {
            return presentScenario(&state, report: report, draft: draft)
        }
        let effect = start(&state, query: .init(kind: .monthForecast), question: "")
        state.pendingScenario = draft
        return effect
    }

    private func presentScenario(_ state: inout State, report: MonthForecast, draft: WhatIfDraft) -> Effect<Action> {
        var scenario = ForecastFeature.State(report: report, scenarioDraft: draft, locale: locale)
        if draft.currencyCode.isEmpty {
            scenario.scenarioDraft.currencyCode = scenario.scenarioCurrencies.first?.code ?? ""
        } else if !scenario.scenarioCurrencies.contains(where: { $0.code == draft.currencyCode }) {
            state.failure = .scenarioCurrencyUnavailable
            return .none
        }
        state.failure = nil
        state.scenario = scenario
        return draft.amount.isEmpty ? .none : .send(.scenario(.presented(.simulateTapped)))
    }

    private func chooseRentMerchant(_ state: inout State, query: AssistantQuery) -> Effect<Action> {
        guard !state.merchants.isEmpty else { state.failure = .merchantNotFound; return .none }
        state.pendingRentQuery = query
        state.isRentMerchantSelectionPresented = true
        state.failure = nil
        return .none
    }

    private func start(_ state: inout State, query: AssistantQuery?, question: String,
                       preservingPresentation: Bool = false) -> Effect<Action> {
        let id = uuid()
        state.pendingRentQuery = nil
        state.isRentMerchantSelectionPresented = false
        state.requestID = id
        state.pendingScenario = nil
        state.answer = nil
        state.isAnswerPresented = preservingPresentation && state.isAnswerPresented
        state.failure = nil
        state.drilldown = nil
        state.isDrilldownPresented = false
        let snapshot = state.snapshot
        let date = now
        if !state.isCurrent(on: date) {
            state.previousQuery = nil
        }
        state.referenceDate = date
        let calendar = state.calendar
        let locale = locale
        let client = client
        return .run { send in
            do {
                let resolved: AssistantQuery
                if let query { resolved = query }
                else { resolved = try await client.interpret(question, locale) }
                try Task.checkCancellation()
                let answer = try await client.answer(resolved, snapshot, date, calendar)
                try Task.checkCancellation()
                await send(.response(id, .success(answer)))
            } catch is CancellationError {
                // Cancel/clear/context changes own state cleanup; late results are also checked by request ID.
            } catch {
                guard !Task.isCancelled else { return }
                await send(.response(id, .failure(error as? AssistantError ?? .calculationFailed)))
            }
        }
        .cancellable(id: CancelID.question, cancelInFlight: true)
    }
}
