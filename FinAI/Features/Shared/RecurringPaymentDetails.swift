//
//  RecurringPaymentDetails.swift
//  FinAI
//
//  Created by Tommy on 29.12.26.
//

import SwiftUI

struct RecurringPaymentDetails: View {
    let payment: RecurringPayment
    let account: Account?

    var body: some View {
        LabeledContent {
            MoneyText(money: payment.money)
        } label: {
            Text(verbatim: payment.merchant)
                .font(.headline)
        }
        if let account {
            LabeledContent(.account) { Text(verbatim: account.name) }
        }
        LabeledContent(.interval) { Text(title(for: payment.cadence)) }
        if payment.isSubscriptionCandidate {
            Text(.possibleSubscription)
        }
        LabeledContent(.matchingPayments) { Text(payment.transactionIDs.count, format: .number) }
        LabeledContent(.firstObserved) { Text(payment.firstDate, format: .dateTime.day().month().year()) }
        LabeledContent(.lastObserved) { Text(payment.lastDate, format: .dateTime.day().month().year()) }
        LabeledContent(.nextDateFromPattern) { Text(payment.expectedDate, format: .dateTime.day().month().year()) }
        Text(payment.isStale
             ? .staleRecurringPaymentExplanation
             : .recurringEstimateExplanation)
            .font(.footnote)
            .foregroundStyle(.secondary)
    }

    private func title(for cadence: RecurringPayment.Cadence) -> LocalizedStringResource {
        switch cadence {
        case .weekly: .weekly
        case .monthly: .monthly
        case .yearly: .yearly
        }
    }
}
