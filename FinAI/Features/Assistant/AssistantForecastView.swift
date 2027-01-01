//
//  AssistantForecastView.swift
//  FinAI
//
//  Created by Tommy on 31.12.26.
//

import SwiftUI

struct AssistantForecastView: View {
    let report: MonthForecast
    let accounts: [Account]
    let showPayment: (RecurringPayment.ID) -> Void

    var body: some View {
        Section(.monthEndForecast) {
            LabeledContent(.forecastRecordedThrough) {
                Text(report.throughDay, format: .dateTime.day().month(.wide).year())
            }
            Text(report.remainingDays == 0 ? .assistantMonthComplete : .assistantUpcomingExplanation)
                .font(.footnote)
            Text(.forecastSummaryExplanation).font(.footnote).foregroundStyle(.secondary)
        }
        if report.currencies.isEmpty {
            Section { Text(.forecastNoHistory) }
        }
        ForEach(report.currencies) { currency in
            Section(currency.id) {
                if let projection = currency.projection {
                    MoneyMetricRow(title: .assistantRemainingExpenses, money: projection.remainingExpenses)
                        .font(.headline)
                        .accessibilityIdentifier("\(AccessibilityID.assistantRemainingExpenses)-\(currency.id)")
                    MoneyMetricRow(title: .forecastRemainingRecurring, money: currency.recurringTotal)
                    MoneyMetricRow(title: .forecastRemainingVariable, money: projection.remainingVariableExpenses)
                    MoneyMetricRow(title: .forecastMonthNetSpending, money: projection.netSpending)
                } else {
                    Text(.forecastCurrencyHistoryMissing)
                    if !currency.upcoming.isEmpty {
                        MoneyMetricRow(title: .forecastRemainingRecurring, money: currency.recurringTotal)
                    }
                }
                if !currency.upcoming.isEmpty {
                    Text(.assistantUpcomingPayments).font(.headline)
                    ForEach(currency.upcoming) { occurrence in
                        paymentRow(occurrence)
                    }
                } else if report.remainingDays > 0 {
                    Text(.assistantNoUpcoming).foregroundStyle(.secondary)
                }
            }
        }
        Section {
            DisclosureGroup {
                LabeledContent(.forecastHistoryMonth) {
                    Text(report.basisMonth, format: .dateTime.month(.wide).year())
                }
                Text(.forecastMethodExplanation)
                Text(.forecastLimitations)
            } label: { Text(.forecastAssumptions) }
        }
    }

    private func paymentRow(_ occurrence: MonthForecast.Occurrence) -> some View {
        let payment = occurrence.payment
        return Button { showPayment(payment.id) } label: {
            VStack(alignment: .leading, spacing: FinanceStyle.Spacing.tight) {
                Text(occurrence.date, format: .dateTime.day().month(.wide))
                Text(verbatim: payment.merchant).font(.headline)
                MoneyText(money: payment.money)
                if let account = accounts.first(where: { $0.id == payment.id.accountID }) {
                    Text(verbatim: account.name).foregroundStyle(.secondary)
                }
                Text(.assistantPaymentHistory).font(.footnote)
            }
        }
        .accessibilityIdentifier(AccessibilityID.assistantUpcomingPayment)
    }
}
