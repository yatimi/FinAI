//
//  AssistantRecurringView.swift
//  FinAI
//
//  Created by Tommy on 29.12.26.
//

import SwiftUI

struct AssistantRecurringView: View {
    let payments: [RecurringPayment]
    let accounts: [Account]
    let subscriptionsOnly: Bool
    let switchScope: () -> Void
    let showPayment: (RecurringPayment.ID) -> Void

    var body: some View {
        Section(subscriptionsOnly ? .assistantPossibleSubscriptions : .regularPayments) {
            Text(.assistantRecurringScope).font(.footnote).foregroundStyle(.secondary)
            Button(subscriptionsOnly ? .assistantAllRecurring : .assistantOnlySubscriptions, action: switchScope)
                .accessibilityIdentifier(AccessibilityID.assistantRecurringScope)
        }
        if payments.isEmpty {
            Section {
                Text(subscriptionsOnly ? .assistantNoSubscriptions : .noRecurringPaymentsExplanation)
            }
        }
        ForEach(payments) { payment in
            Section {
                RecurringPaymentDetails(payment: payment, account: accounts.first { $0.id == payment.id.accountID })
                Button(.assistantViewTransactions) { showPayment(payment.id) }
                    .accessibilityHint(Text(verbatim: payment.merchant))
                    .accessibilityIdentifier(AccessibilityID.assistantPaymentRows)
            }
        }
        Section {
            Text(.recurringDetectionExplanation)
            Text(.recurringLimitationsExplanation)
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
    }
}
