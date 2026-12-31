//
//  PaydayView.swift
//  FinAI
//
//  Created by Tommy on 31.12.26.
//

import ComposableArchitecture
import SwiftUI

struct PaydayView: View {
    private enum Field { case currency, available, bills, buffer }

    @Bindable var store: StoreOf<PaydayFeature>
    @Environment(\.dismiss) private var dismiss
    @FocusState private var editing: Field?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker(.paydayDate, selection: $store.draft.payday, in: store.tomorrow..., displayedComponents: .date)
                        .environment(\.calendar, store.calendar)
                        .environment(\.timeZone, store.calendar.timeZone)
                    LabeledContent(.currency) {
                        TextField(.paydayCode, text: $store.draft.currencyCode)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .focused($editing, equals: .currency)
                            .accessibilityIdentifier(AccessibilityID.paydayCurrency)
                    }
                    amount(.paydayAvailable, field: .available, text: $store.draft.available)
                        .accessibilityIdentifier(AccessibilityID.paydayAvailable)
                    amount(.paydayBills, field: .bills, text: $store.draft.bills)
                    amount(.paydayBuffer, field: .buffer, text: $store.draft.buffer)
                } header: { Text(.paydayInputs) } footer: { Text(.paydayExplanation) }
                Section {
                    Button(.paydayCalculate) {
                        editing = nil
                        store.send(.calculateTapped)
                    }
                    .accessibilityIdentifier(AccessibilityID.paydayCalculate)
                    if store.invalid {
                        Text(.paydayInvalid).foregroundStyle(FinanceStyle.ColorRole.danger)
                    }
                }
                if let result = store.result {
                    Section {
                        LabeledContent(.paydayDays, value: result.days, format: .number)
                        MoneyMetricRow(title: .paydayReserved, money: result.reserved)
                        if let daily = result.daily {
                            MoneyMetricRow(title: .paydayRemaining, money: result.remaining)
                            MoneyMetricRow(title: .paydayDaily, money: daily)
                        } else {
                            MoneyMetricRow(title: .paydayShortfall, money: result.remaining)
                        }
                    } footer: { Text(.paydayMethod) }
                }
            }
            .multilineTextAlignment(.trailing)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(.paydayTitle)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button(.done) { dismiss() } }
            }
        }
    }

    private func amount(_ title: LocalizedStringResource, field: Field, text: Binding<String>) -> some View {
        LabeledContent(title) {
            TextField(title, text: text)
                .keyboardType(.decimalPad)
                .focused($editing, equals: field)
        }
    }
}
