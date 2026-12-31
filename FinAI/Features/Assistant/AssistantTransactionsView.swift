//
//  AssistantTransactionsView.swift
//  FinAI
//
//  Created by Tommy on 18.10.26.
//

import ComposableArchitecture
import SwiftUI

struct AssistantTransactionsView: View {
    let store: StoreOf<AssistantFeature>

    var body: some View {
        List {
            if let payment = store.drilldown?.payment {
                Section {
                    Text(verbatim: payment.merchant).font(.headline)
                    if let account = store.snapshot.accounts.first(where: { $0.id == payment.id.accountID }) {
                        LabeledContent(.account) { Text(verbatim: account.name) }
                    }
                    LabeledContent(.matchingPayments) { Text(payment.transactionIDs.count, format: .number) }
                }
            } else if let drilldown = store.drilldown {
                Section {
                    AssistantPeriodLabel(interval: drilldown.interval, period: drilldown.query.period)
                    Text(verbatim: drilldown.currency.code)
                    if let merchant = drilldown.query.merchant { Text(verbatim: merchant) }
                    if let category = drilldown.query.category { Text(category.title) }
                    if let excluded = drilldown.query.excludedMerchant {
                        Text(.assistantExcludedMerchant)
                        Text(verbatim: excluded)
                    }
                    if !drilldown.query.kind.isSpending {
                        Text(drilldown.query.kind.answerTitle).font(.headline)
                        Text(drilldown.query.kind.scopeExplanation).font(.footnote).foregroundStyle(.secondary)
                    } else if drilldown.query.period != .previousThreeFullMonths {
                        Text(.spendingDrilldownExplanation).font(.footnote).foregroundStyle(.secondary)
                    }
                    if drilldown.query.period == .previousThreeFullMonths {
                        Text(.assistantRangeExplanation).font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
            let rows = store.drilldownTransactions
            if rows.isEmpty {
                Text(.noMatchingTransactions)
            }
            ForEach(rows) { transaction in
                Button { store.send(.transactionTapped(transaction.id)) } label: {
                    TransactionRow(transaction: transaction).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .navigationTitle(.transactions)
        .accessibilityIdentifier(AccessibilityID.assistantTransactions)
    }
}
