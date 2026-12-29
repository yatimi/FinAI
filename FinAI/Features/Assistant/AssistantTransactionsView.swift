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
            if let drilldown = store.drilldown {
                Section {
                    AssistantPeriodLabel(interval: drilldown.interval, period: drilldown.query.period)
                    Text(verbatim: drilldown.currency.code)
                    if let merchant = drilldown.query.merchant { Text(verbatim: merchant) }
                    if let category = drilldown.query.category { Text(category.title) }
                    if let excluded = drilldown.query.excludedMerchant {
                        Text(.assistantExcludedMerchant)
                        Text(verbatim: excluded)
                    }
                    Text(drilldown.query.period == .previousThreeFullMonths ? .assistantRangeExplanation : .spendingDrilldownExplanation).font(.footnote).foregroundStyle(.secondary)
                }
            }
            if store.drilldownTransactions.isEmpty {
                Text(.noMatchingTransactions)
            }
            ForEach(store.drilldownTransactions) { transaction in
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
