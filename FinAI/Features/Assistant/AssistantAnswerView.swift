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
            Text(answer.query.kind.answerTitle)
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
            Text(answer.query.kind.scopeExplanation).font(.footnote).foregroundStyle(.secondary)
            if isRange {
                Text(.assistantRangeExplanation).font(.footnote).foregroundStyle(.secondary)
            } else if answer.comparison != nil {
                Text(.monthlyComparisonExplanation).font(.footnote).foregroundStyle(.secondary)
            }
        }
        if answer.totals.isEmpty {
            Section {
                Text(isRange || !answer.query.kind.isSpending ? .noMatchingTransactions : .noExpensesOrRefundsInTheseTwoMonths)
            }
        }
        ForEach(answer.totals, id: \.currency) { total in
            Section(total.currency.code) {
                let entry = answer.comparison?.currencies.first { $0.currency == total.currency }
                if isRange && entry?.hasCurrentRecords == false {
                    Text(.noMatchingTransactions)
                } else {
                    if case let .cashFlow(summaries) = answer.result,
                       let summary = summaries.first(where: { $0.currency == total.currency }) {
                        MoneyMetricRow(title: .income, money: summary.income)
                        MoneyMetricRow(title: .expenses, money: summary.expenses)
                        MoneyMetricRow(title: .refunds, money: summary.refunds)
                        MoneyMetricRow(title: .netFlow, money: summary.netFlow).font(.headline)
                    } else if answer.query.kind == .income {
                        MoneyMetricRow(title: .income, money: total)
                    } else {
                        MoneyMetricRow(title: isRange ? .netSpending : .currentMonthNetSpending, money: total)
                    }
                    Button(.assistantViewTransactions) { showTransactions(answer.interval.start, total.currency) }
                        .accessibilityIdentifier("\(AccessibilityID.assistantCurrentTransactions)-\(total.currency.code)")
                }
                if let report = answer.comparison, let spending = entry {
                    LabeledContent(isRange ? .assistantPreviousPeriod : .previousMonth) {
                        AssistantPeriodLabel(interval: report.previousInterval, period: answer.query.period)
                            .accessibilityIdentifier(AccessibilityID.assistantPreviousPeriod)
                    }
                    if isRange && !spending.hasPreviousRecords {
                        Text(.noMatchingTransactions)
                    } else {
                        MoneyMetricRow(title: isRange ? .assistantPreviousTotal : .previousMonthNetSpending,
                                       money: spending.previous)
                        Button(isRange ? .assistantPriorTransactions : .assistantViewPreviousTransactions) {
                            showTransactions(report.previousInterval.start, spending.currency)
                        }
                    }
                    if let change = spending.change {
                        changes(for: spending, change: change)
                    } else {
                        Text(.assistantMissingPeriod)
                            .accessibilityIdentifier(AccessibilityID.assistantMissingPeriod)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func changes(for spending: AssistantComparison.Entry, change: Money) -> some View {
        MoneyMetricRow(title: .changeInNetSpending, money: change)
        if let ratio = spending.changeRatio {
            LabeledContent(.percentageChange) { Text(ratio, format: .percent.precision(.fractionLength(1))) }
        } else {
            Text(.assistantNoRatio).font(.footnote).foregroundStyle(.secondary)
        }
        let changes = answer.categoryChanges.filter { $0.change.currency == spending.currency }
        Text(.assistantCategoryChanges).font(.headline)
        if changes.isEmpty { Text(.assistantNoCategoryChanges) }
        ForEach(changes) { change in
            MoneyMetricRow(title: change.category.title, money: change.change)
        }
    }
}
