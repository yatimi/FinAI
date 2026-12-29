//
//  AssistantAnswerView.swift
//  FinAI
//
//  Created by Tommy on 18.10.26.
//

import SwiftUI

struct AssistantAnswerView: View {
    let answer: AssistantAnswer
    let showTransactions: (Date, Currency) -> Void

    var body: some View {
        let isRange = answer.query.period == .previousThreeFullMonths
        Section(.assistantAnswerScope) {
            Text(answer.query.kind == .comparison ? .assistantComparison : .netSpending)
                .font(.headline)
            AssistantPeriodLabel(interval: answer.interval, period: answer.query.period)
                .accessibilityIdentifier(AccessibilityID.assistantAnswerMonth)
            if let merchant = answer.query.merchant { Text(verbatim: merchant) }
            if let category = answer.query.category { Text(category.title) }
            if let excluded = answer.query.excludedMerchant {
                Text(.assistantExcludedMerchant).font(.headline)
                Text(verbatim: excluded)
                Text(.assistantExclusionExplanation).font(.footnote).foregroundStyle(.secondary)
            }
            Text(.assistantScopeExplanation).font(.footnote).foregroundStyle(.secondary)
            if isRange {
                Text(.assistantRangeExplanation).font(.footnote).foregroundStyle(.secondary)
            } else if answer.comparison != nil {
                Text(.monthlyComparisonExplanation).font(.footnote).foregroundStyle(.secondary)
            }
        }
        if answer.totals.isEmpty {
            Section { Text(isRange ? .noMatchingTransactions : .noExpensesOrRefundsInTheseTwoMonths) }
        }
        ForEach(answer.totals, id: \.currency) { total in
            Section(total.currency.code) {
                MoneyMetricRow(title: isRange ? .netSpending : .currentMonthNetSpending,
                               money: total)
                Button(.assistantViewTransactions) { showTransactions(answer.interval.start, total.currency) }
                    .accessibilityIdentifier("\(AccessibilityID.assistantCurrentTransactions)-\(total.currency.code)")
                if let report = answer.comparison,
                   let spending = report.currencies.first(where: { $0.currency == total.currency }) {
                    LabeledContent(.previousMonth) {
                        Text(report.previousMonth, format: .dateTime.month(.wide).year())
                    }
                    MoneyMetricRow(title: .previousMonthNetSpending, money: spending.previous)
                    MoneyMetricRow(title: .changeInNetSpending, money: spending.change)
                    if let ratio = spending.changeRatio {
                        LabeledContent(.percentageChange) { Text(ratio, format: .percent.precision(.fractionLength(1))) }
                    } else {
                        Text(.percentageChangeUnavailableExplanation).font(.footnote).foregroundStyle(.secondary)
                    }
                    Button(.assistantViewPreviousTransactions) { showTransactions(report.previousMonth, spending.currency) }
                    let changes = answer.categoryChanges.filter { $0.change.currency == spending.currency }
                    Text(.assistantCategoryChanges).font(.headline)
                    if changes.isEmpty { Text(.assistantNoCategoryChanges) }
                    ForEach(changes) { change in
                        MoneyMetricRow(title: change.category.title, money: change.change)
                    }
                }
            }
        }
    }
}
