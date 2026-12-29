//
//  AccessibilityID.swift
//  FinAI
//
//  Created by Tommy on 04.10.26.
//

/// Stable automation identifiers shared by the app and its UI tests.
enum AccessibilityID {
    static let openSettings = "openSettings"
    static let closeSettings = "closeSettings"
    static let settingsAppearance = "settingsAppearance"
    static let settingsLanguage = "settingsLanguage"
    static let settingsPrivacy = "settingsPrivacy"
    static let whatIfKeyboardDone = "whatIfKeyboardDone"
    static let openWhatIf = "openWhatIf"
    static let whatIfAmount = "whatIfAmount"
    static let whatIfChange = "whatIfChange"
    static let whatIfCurrency = "whatIfCurrency"
    static let whatIfCalculate = "whatIfCalculate"
    static let whatIfReset = "whatIfReset"
    static let whatIfError = "whatIfError"

    static let openMonthForecast = "openMonthForecast"
    static let assistantFollowUpPeriod = "assistant-follow-up-period"
    static let assistantAnswerMonth = "assistant-answer-month"
    static let openAssistant = "openAssistant"
    static let assistantThisMonth = "assistantThisMonth"
    static let assistantComparePeriods = "assistant-compare-periods"
    static let assistantPreviousPeriod = "assistant-previous-period"
    static let assistantMissingPeriod = "assistant-missing-period"
    static let assistantIncome = "assistant-income"
    static let assistantCashFlow = "assistant-cash-flow"
    static let assistantSwitchMetric = "assistant-switch-metric"
    static let assistantThreeMonths = "assistantThreeMonths"
    static let assistantChooseMerchant = "assistantChooseMerchant"
    static let assistantCompare = "assistantCompare"
    static let assistantQuestion = "assistantQuestion"
    static let assistantAsk = "assistantAsk"
    static let assistantCurrentTransactions = "assistantCurrentTransactions"
    static let assistantTransactions = "assistantTransactions"
    static let editTransaction = "editTransaction"
    static let saveTransaction = "saveTransaction"
    static let editTransactionMerchant = "editTransactionMerchant"
    static let editTransactionAmount = "editTransactionAmount"
    static let editTransactionCurrency = "editTransactionCurrency"
    static let transactionEditError = "transactionEditError"
    static let compactImportReview = "compactImportReview"
    static func importDetails(row: Int) -> String { "importDetails-\(row)" }

    static let dataError = "dataError"
    static let openImport = "openImport"
    static let openRecurringPayments = "openRecurringPayments"
    static let spendingAnalytics = "spendingAnalytics"
    static let recurringPayments = "recurringPayments"
    static let importError = "importError"
    static let chooseCSV = "chooseCSV"
    static let previewImport = "previewImport"
    static let confirmSelectedImport = "confirmSelectedImport"
    static let loadDemo = "loadDemo"
    static let dashboard = "dashboard"
    static let openBudgets = "openBudgets"
    static let budgetLimit = "budgetLimit"
    static let saveBudget = "saveBudget"
    static let openGoals = "openGoals"
    static let goalName = "goalName"
    static let goalTarget = "goalTarget"
    static let goalSaved = "goalSaved"
    static let saveGoal = "saveGoal"
    static let importAccountName = "importAccountName"
    static let importCurrency = "importCurrency"
    static let rulePattern = "rulePattern"
    static let ruleMerchant = "ruleMerchant"
    static let saveMerchantRule = "saveMerchantRule"
    static let transactionList = "transactionList"
    static let transactionFilters = "transactionFilters"
    static let resetTransactionFilters = "resetTransactionFilters"

    static func duplicateDecision(row: Int) -> String { "duplicateDecision-\(row)" }
    static func saveRule(row: Int) -> String { "saveRule-\(row)" }
}
