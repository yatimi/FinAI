//
//  AssistantQuery+Localization.swift
//  FinAI
//
//  Created by Tommy on 29.12.26.
//

import Foundation

extension AssistantQuery.Kind {
    var answerTitle: LocalizedStringResource {
        switch self {
        case .monthForecast: .monthEndForecast
        case .recurringPayments: .regularPayments
        case .possibleSubscriptions: .assistantPossibleSubscriptions
        case .income: .income
        case .cashFlow: .netFlow
        case .comparison: .assistantComparison
        case .spending, .merchant: .netSpending
        }
    }

    var scopeExplanation: LocalizedStringResource {
        switch self {
        case .monthForecast: .forecastSummaryExplanation
        case .recurringPayments, .possibleSubscriptions: .recurringDetectionExplanation
        case .income: .assistantIncomeExplanation
        case .cashFlow: .dashboardTotalsExplanation
        case .spending, .merchant, .comparison: .assistantScopeExplanation
        }
    }
}
