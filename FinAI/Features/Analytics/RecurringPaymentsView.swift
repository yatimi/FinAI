//
//  RecurringPaymentsView.swift
//  FinAI
//
//  Created by Tommy on 30.09.26.
//

import ComposableArchitecture
import SwiftUI

struct RecurringPaymentsView: View {
    let store: StoreOf<AppFeature>

    private var payments: [RecurringPayment] { store.overview?.recurringPayments ?? [] }
    private var accounts: [Account] { store.overview?.snapshot.accounts ?? [] }

    var body: some View {
        List {
            Section {
                Text(.recurringDetectionExplanation)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if payments.isEmpty {
                Text(.noRecurringPaymentsExplanation)
            }
            ForEach(payments) { payment in
                Section {
                    RecurringPaymentDetails(payment: payment, account: accounts.first { $0.id == payment.id.accountID })
                }
            }
            Section {
                Text(.recurringLimitationsExplanation)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle(.regularPayments)
        .accessibilityIdentifier(AccessibilityID.recurringPayments)
    }
}
