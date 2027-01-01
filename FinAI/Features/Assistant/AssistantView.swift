//
//  AssistantView.swift
//  FinAI
//
//  Created by Tommy on 18.10.26.
//

import ComposableArchitecture
import SwiftUI

struct AssistantView: View {
    @Bindable var store: StoreOf<AssistantFeature>
    @Environment(\.scenePhase) private var scenePhase
    @State private var isMerchantListExpanded = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(.assistantIntroduction)
                    Text(.assistantPrivacyExplanation).font(.footnote).foregroundStyle(.secondary)
                }
                Section(.assistantSuggestedQuestions) {
                    let merchants = store.merchants
                    Button(.assistantThisMonthQuestion) { store.send(.suggested(AssistantQuery(kind: .spending))) }
                        .accessibilityIdentifier(AccessibilityID.assistantThisMonth)
                    Button(.assistantLastMonthQuestion) { store.send(.suggested(AssistantQuery(kind: .spending, period: .lastMonth))) }
                    Button(.assistantCompareQuestion) { store.send(.suggested(AssistantQuery(kind: .comparison))) }
                        .accessibilityIdentifier(AccessibilityID.assistantCompare)
                    Button(.assistantThreeMonthsQuestion) {
                        store.send(.suggested(AssistantQuery(kind: .spending, period: .previousThreeFullMonths)))
                    }
                    .accessibilityIdentifier(AccessibilityID.assistantThreeMonths)
                    DisclosureGroup {
                        ForEach(AssistantCategoryVocabulary.categories, id: \.self) { category in
                            Button(category.title) { store.send(.suggested(AssistantQuery(kind: .spending, category: category))) }
                        }
                    } label: { Text(.assistantCategoryQuestion) }
                    if !merchants.isEmpty {
                        Menu {
                            ForEach(merchants, id: \.self) { merchant in
                                Button(merchant) { store.send(.suggested(AssistantQuery(kind: .merchant, merchant: merchant))) }
                            }
                        } label: { Text(.assistantMerchantQuestion) }
                    }
                    Button(.assistantIncomeQuestion) { store.send(.suggested(AssistantQuery(kind: .income))) }
                        .accessibilityIdentifier(AccessibilityID.assistantIncome)
                    Button(.assistantCashFlowQuestion) { store.send(.suggested(AssistantQuery(kind: .cashFlow))) }
                        .accessibilityIdentifier(AccessibilityID.assistantCashFlow)
                    Button(.assistantRecurringQuestion) {
                        store.send(.suggested(.init(kind: .recurringPayments, period: .history)))
                    }
                    .accessibilityIdentifier(AccessibilityID.assistantRecurring)
                    Button(.assistantSubscriptionsQuestion) {
                        store.send(.suggested(.init(kind: .possibleSubscriptions, period: .history)))
                    }
                    .accessibilityIdentifier(AccessibilityID.assistantSubscriptions)
                    Button(.assistantForecastQuestion) { store.send(.suggested(.init(kind: .monthForecast))) }
                        .accessibilityIdentifier(AccessibilityID.assistantForecast)
                    Button(.assistantWhatIfQuestion) { store.send(.openScenario) }
                        .accessibilityIdentifier(AccessibilityID.openWhatIf)
                    Button(.paydayQuestion) { store.send(.openPayday) }
                        .accessibilityIdentifier(AccessibilityID.openPayday)
                }
                Section(.assistantYourQuestion) {
                    Group {
                        TextField(.assistantQuestionPlaceholder, text: $store.question, axis: .vertical)
                            .lineLimit(2...5)
                            .accessibilityIdentifier(AccessibilityID.assistantQuestion)
                        Text(.assistantQuestionLimit).font(.footnote).foregroundStyle(.secondary)
                        if store.availability != .available {
                            Text(availabilityExplanation).font(.footnote).foregroundStyle(.secondary)
                            Text(.assistantFollowUpTextExplanation).font(.footnote).foregroundStyle(.secondary)
                            Button(.assistantCheckAvailability) { store.send(.task) }
                        }
                        Button(.assistantAsk) { store.send(.askTapped) }
                            .disabled(store.question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || store.question.count > 1_000)
                            .accessibilityIdentifier(AccessibilityID.assistantAsk)
                    }
                }
                if store.isLoading {
                    Section {
                        ProgressView().accessibilityLabel(.assistantWorking)
                        Button(.cancel) { store.send(.cancelTapped) }
                    }
                }
                if let failure = store.failure {
                    Section { Text(errorExplanation(failure)).foregroundStyle(.secondary) }
                }
            }
            .navigationTitle(.assistant)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(.assistantClear) { store.send(.clearTapped) }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(.done) { store.send(.closeTapped) }
                }
            }
            .navigationDestination(isPresented: $store.isAnswerPresented) {
                answerContent
            }
            .sheet(item: $store.scope(state: \.detail, action: \.detail)) { TransactionDetailView(store: $0) }
        }
        .sheet(item: $store.scope(state: \.payday, action: \.payday)) { PaydayView(store: $0) }
        .sheet(item: $store.scope(state: \.scenario, action: \.scenario)) { scenario in
            NavigationStack {
                WhatIfView(store: scenario)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button(.done) { scenario.send(.closeTapped) }
                        }
                    }
            }
        }
        .sheet(isPresented: $store.isRentMerchantSelectionPresented, onDismiss: {
            store.send(.rentSelectionCancelled)
        }) {
            AssistantRentMerchantView(merchants: store.merchants,
                                      choose: { store.send(.rentMerchantChosen($0)) },
                                      cancel: { store.send(.rentSelectionCancelled) })
        }
        .task { store.send(.task) }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { store.send(.task) }
        }
    }

    private var answerContent: some View {
        List {
            if let answer = store.answer {
                if case let .forecast(report) = answer.result {
                    Section {
                        Button(.whatIfTitle) { store.send(.openScenario) }
                            .accessibilityIdentifier(AccessibilityID.openWhatIf)
                    }
                    AssistantForecastView(report: report, accounts: store.snapshot.accounts) {
                        store.send(.showPayment($0))
                    }
                } else if case let .recurring(payments) = answer.result {
                    AssistantRecurringView(payments: payments, accounts: store.snapshot.accounts,
                                           subscriptionsOnly: answer.query.kind == .possibleSubscriptions,
                                           switchScope: { store.send(.switchRecurringScope) },
                                           showPayment: { store.send(.showPayment($0)) })
                } else {
                    periodAnswer(answer)
                }
            }
            if store.isLoading {
                Section {
                    ProgressView().accessibilityLabel(.assistantWorking)
                    Button(.cancel) { store.send(.cancelTapped) }
                }
            }
        }
        .navigationTitle(.assistantAnswer)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(.assistantClear) { store.send(.clearTapped) }
            }
        }
        .navigationDestination(isPresented: $store.isDrilldownPresented) {
            AssistantTransactionsView(store: store)
        }
    }

    @ViewBuilder
    private func periodAnswer(_ answer: AssistantAnswer) -> some View {
        Section(.assistantFollowUp) {
            if answer.query.kind.isSpending {
                Text(.assistantFollowUpExplanation).font(.footnote).foregroundStyle(.secondary)
            } else {
                Button(answer.query.kind == .income ? .assistantAndCashFlow : .assistantAndIncome) {
                    store.send(.switchFlowMetric)
                }
                .accessibilityIdentifier(AccessibilityID.assistantSwitchMetric)
            }
            Button(answer.query.period == .thisMonth ? .assistantFollowUpLastMonth : .assistantFollowUpThisMonth) {
                store.send(.followUp(answer.query.period == .thisMonth ? .lastMonth : .thisMonth))
            }
            .accessibilityIdentifier(AccessibilityID.assistantFollowUpPeriod)
            if answer.query.period == .previousThreeFullMonths {
                if answer.query.kind.isSpending && answer.comparison == nil {
                    Button(.assistantComparePeriods) { store.send(.comparePeriods) }
                        .accessibilityIdentifier(AccessibilityID.assistantComparePeriods)
                }
                Button(.assistantFollowUpLastMonth) { store.send(.followUp(.lastMonth)) }
            } else {
                Button(.assistantFollowUpThreeMonths) { store.send(.followUp(.previousThreeFullMonths)) }
            }
            if answer.query.kind.isSpending {
                let merchants = store.merchants
                let options = merchants.filter { $0 != answer.query.excludedMerchant }
                if !options.isEmpty {
                    DisclosureGroup(isExpanded: $isMerchantListExpanded) {
                        ForEach(options, id: \.self) { merchant in
                            Button(merchant) {
                                isMerchantListExpanded = false
                                store.send(.merchantChosen(merchant))
                            }
                        }
                    } label: { Text(.assistantChooseMerchant) }
                    .accessibilityIdentifier(AccessibilityID.assistantChooseMerchant)
                }
                if !merchants.isEmpty {
                    Button(.assistantWithoutRent) { store.send(.withoutRentTapped) }
                }
                if answer.query.excludedMerchant != nil {
                    Button(.assistantRemoveExclusion) { store.send(.removeExclusionTapped) }
                }
            }
        }
        AssistantAnswerView(answer: answer) { start, currency in
            store.send(.showTransactions(start, currency))
        }
    }

    private var availabilityExplanation: LocalizedStringResource {
        switch store.availability {
        case .available: .assistantIntroduction
        case .deviceNotSupported: .assistantDeviceUnavailable
        case .notEnabled: .assistantEnableIntelligence
        case .notReady: .assistantModelNotReady
        case .unsupportedLanguage: .assistantLanguageUnavailable
        }
    }

    private func errorExplanation(_ error: AssistantError) -> LocalizedStringResource {
        switch error {
        case .unsupportedQuestion: .assistantUnsupportedQuestion
        case .invalidScenario: .assistantInvalidScenario
        case .scenarioCurrencyUnavailable: .whatIfNeedsForecast
        case .merchantNotFound, .ambiguousMerchant: .assistantChooseSavedMerchant
        case .modelUnavailable: .assistantModelUnavailable
        case .interpretationFailed: .assistantInterpretationFailed
        case .calculationFailed: .assistantCalculationFailed
        }
    }
}
