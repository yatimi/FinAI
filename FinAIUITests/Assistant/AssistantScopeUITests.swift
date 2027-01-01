//
//  AssistantScopeUITests.swift
//  FinAIUITests
//
//  Created by Tommy on 30.10.26.
//

import XCTest

final class AssistantScopeUITests: XCTestCase {
    @MainActor
    func testPaydayRequiresConfirmationAndDiscardsAmounts() {
        continueAfterFailure = false
        let app = launch()
        let suggestion = app.buttons[AccessibilityID.openPayday]
        reveal(suggestion, in: app)
        suggestion.tap()
        let code = app.textFields[AccessibilityID.paydayCurrency]
        XCTAssertTrue(code.waitForExistence(timeout: 10))
        code.tap()
        code.typeText("EUR")
        let amount = app.textFields[AccessibilityID.paydayAvailable]
        amount.tap()
        amount.typeText("120")
        let confirm = app.buttons[AccessibilityID.paydayCalculate]
        reveal(confirm, in: app)
        confirm.tap()
        let daily = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS %@",
                                                        "Daily budget", "120.00")).firstMatch
        reveal(daily, in: app)
        app.navigationBars.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(amount.waitForNonExistence(timeout: 5))
        suggestion.tap()
        XCTAssertTrue(amount.waitForExistence(timeout: 5))
        XCTAssertNotEqual(amount.value as? String, "120")
        XCTAssertFalse(daily.exists)
    }

    @MainActor
    func testSuggestedScenarioStartsEmptyAndCanBeDismissed() {
        continueAfterFailure = false
        let app = launch()
        let suggestion = app.buttons[AccessibilityID.openWhatIf]
        reveal(suggestion, in: app)
        suggestion.tap()
        let amount = app.textFields[AccessibilityID.whatIfAmount]
        XCTAssertTrue(amount.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons[AccessibilityID.whatIfReset].exists)
        app.navigationBars.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(amount.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.navigationBars["Assistant"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testTypedRentIncreaseOpensEditableScenario() {
        continueAfterFailure = false
        let app = launch()
        let field = app.descendants(matching: .any).matching(identifier: AccessibilityID.assistantQuestion).firstMatch
        reveal(field, in: app)
        field.tap()
        field.typeText("What if rent increases by 200 EUR?")
        let ask = app.buttons[AccessibilityID.assistantAsk]
        reveal(ask, in: app)
        ask.tap()
        let amount = app.textFields[AccessibilityID.whatIfAmount]
        XCTAssertTrue(amount.waitForExistence(timeout: 10))
        XCTAssertEqual(amount.value as? String, "200")
        let result = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS %@",
                                                         "Scenario net flow", "1,488.52")).firstMatch
        reveal(result, in: app)
        app.navigationBars.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(amount.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.navigationBars["Assistant"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testForecastOpensFreshScenarioAndReturnsToAnswer() {
        continueAfterFailure = false
        let app = launch()
        let question = app.buttons[AccessibilityID.assistantForecast]
        reveal(question, in: app)
        question.tap()
        let scenario = app.buttons[AccessibilityID.openWhatIf]
        XCTAssertTrue(app.navigationBars["Answer"].waitForExistence(timeout: 10))
        scenario.tap()
        let amount = app.textFields[AccessibilityID.whatIfAmount]
        XCTAssertTrue(amount.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons[AccessibilityID.whatIfReset].exists)
        app.navigationBars.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(amount.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.navigationBars["Answer"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testForecastKeepsCurrenciesSeparateAndHidesHistoricalFilters() {
        continueAfterFailure = false
        let app = launch()
        let question = app.buttons[AccessibilityID.assistantForecast]
        reveal(question, in: app)
        question.tap()
        let eur = app.staticTexts["\(AccessibilityID.assistantRemainingExpenses)-EUR"]
        reveal(eur, in: app)
        XCTAssertFalse(app.buttons[AccessibilityID.assistantFollowUpPeriod].exists)
        XCTAssertFalse(app.buttons[AccessibilityID.assistantChooseMerchant].exists)
        let usd = app.staticTexts["\(AccessibilityID.assistantRemainingExpenses)-USD"]
        reveal(usd, in: app)
        XCTAssertTrue(usd.label.contains("0.00"))
        XCTAssertTrue(app.staticTexts["No recurring charges detected for the rest of this month."].firstMatch.exists)
    }

    @MainActor
    func testRecurringPaymentsToSubscriptionEvidence() {
        continueAfterFailure = false
        let app = launch()
        let question = app.buttons[AccessibilityID.assistantRecurring]
        reveal(question, in: app)
        question.tap()
        let filter = app.buttons[AccessibilityID.assistantRecurringScope]
        XCTAssertTrue(filter.waitForExistence(timeout: 10))
        XCTAssertEqual(filter.label, "Only possible subscriptions")
        filter.tap()
        XCTAssertTrue(app.buttons["All recurring payments"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons[AccessibilityID.assistantFollowUpPeriod].exists)
        let subscription = app.staticTexts["Possible subscription"]
        reveal(subscription, in: app)
        let rows = app.buttons[AccessibilityID.assistantPaymentRows]
        reveal(rows, in: app)
        rows.tap()
        let list = app.collectionViews[AccessibilityID.assistantTransactions]
        XCTAssertTrue(list.waitForExistence(timeout: 10))
        let matches = list.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Spotify"))
        reveal(matches.firstMatch, in: app)
        if matches.count < 3 { list.swipeUp() }
        XCTAssertEqual(matches.count, 3)
        XCTAssertEqual(list.buttons.count, 3)
    }

    @MainActor
    func testIncomeToCashFlowKeepsMonthAndOpensUSDTransactions() {
        continueAfterFailure = false
        let app = launch()
        let question = app.buttons[AccessibilityID.assistantIncome]
        reveal(question, in: app)
        question.tap()
        let month = app.staticTexts[AccessibilityID.assistantAnswerMonth]
        XCTAssertTrue(month.waitForExistence(timeout: 10))
        let current = month.label
        app.buttons[AccessibilityID.assistantFollowUpPeriod].tap()
        XCTAssertTrue(app.buttons["And this month?"].waitForExistence(timeout: 10))
        let selected = month.label
        XCTAssertNotEqual(current, selected)
        let income = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "3,400")).firstMatch
        reveal(income, in: app)
        let change = app.buttons[AccessibilityID.assistantSwitchMetric]
        reveal(change, in: app, upward: false)
        change.tap()
        XCTAssertTrue(app.buttons["And income?"].waitForExistence(timeout: 10))
        XCTAssertEqual(month.label, selected)
        XCTAssertFalse(app.buttons[AccessibilityID.assistantChooseMerchant].exists)
        let usd = app.buttons["\(AccessibilityID.assistantCurrentTransactions)-USD"]
        reveal(usd, in: app)
        usd.tap()
        let list = app.collectionViews[AccessibilityID.assistantTransactions]
        XCTAssertTrue(list.waitForExistence(timeout: 10))
        XCTAssertEqual(list.buttons.count, 1)
        XCTAssertTrue(list.buttons.firstMatch.label.contains("Demo hotel"))
    }

    @MainActor
    func testThreeMonthComparisonShowsMissingHistory() {
        continueAfterFailure = false
        let app = launch()
        let question = app.buttons[AccessibilityID.assistantThreeMonths]
        reveal(question, in: app)
        question.tap()
        let compare = app.buttons[AccessibilityID.assistantComparePeriods]
        reveal(compare, in: app)
        compare.tap()
        let notice = app.staticTexts[AccessibilityID.assistantMissingPeriod].firstMatch
        reveal(notice, in: app)
        XCTAssertFalse(app.staticTexts["Changes by category"].exists)
        XCTAssertFalse(app.buttons["View previous period’s transactions"].exists)
    }

    @MainActor
    func testThreeFullMonthsAtMerchantShowsMatchingRows() {
        continueAfterFailure = false
        let app = launch()
        let question = app.buttons[AccessibilityID.assistantThreeMonths]
        reveal(question, in: app)
        question.tap()
        let scope = app.staticTexts[AccessibilityID.assistantAnswerMonth]
        XCTAssertTrue(scope.waitForExistence(timeout: 10))
        let dates = scope.label
        let merchant = app.buttons[AccessibilityID.assistantChooseMerchant]
        reveal(merchant, in: app, upward: false)
        merchant.tap()
        let rewe = app.buttons.matching(NSPredicate(format: "label == %@", "REWE")).firstMatch
        reveal(rewe, in: app)
        rewe.tap()
        let total = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "216.58")).firstMatch
        reveal(total, in: app)
        reveal(scope, in: app, upward: false)
        XCTAssertEqual(scope.label, dates)
        let transactions = app.buttons["\(AccessibilityID.assistantCurrentTransactions)-EUR"]
        reveal(transactions, in: app)
        transactions.tap()
        let list = app.collectionViews[AccessibilityID.assistantTransactions]
        XCTAssertTrue(list.waitForExistence(timeout: 10))
        XCTAssertTrue(list.staticTexts[dates].exists)
        XCTAssertEqual(list.buttons.count, 4)
        XCTAssertEqual(list.buttons.matching(NSPredicate(format: "label CONTAINS %@", "REWE")).count, 4)
    }

    @MainActor
    func testCategoryRentExclusionAndMonthFollowUpKeepMatchingTransactions() {
        continueAfterFailure = false
        let app = launch()
        app.buttons["Spending by category"].tap()
        app.buttons["Groceries"].tap()
        assertTotal("108.29", in: app)
        excludeRent(in: app)
        let month = app.staticTexts[AccessibilityID.assistantAnswerMonth]
        reveal(month, in: app, upward: false)
        let selected = month.label
        let followUp = app.buttons[AccessibilityID.assistantFollowUpPeriod]
        reveal(followUp, in: app, upward: false)
        followUp.tap()
        XCTAssertTrue(app.buttons["And this month?"].waitForExistence(timeout: 10))
        XCTAssertNotEqual(month.label, selected)
        XCTAssertTrue(app.staticTexts["Groceries"].exists)
        assertTotal("108.29", in: app)
        let transactions = app.buttons["\(AccessibilityID.assistantCurrentTransactions)-EUR"]
        reveal(transactions, in: app)
        transactions.tap()
        let list = app.collectionViews[AccessibilityID.assistantTransactions]
        XCTAssertTrue(list.waitForExistence(timeout: 10))
        XCTAssertEqual(list.buttons.count, 2)
        XCTAssertEqual(list.buttons.matching(NSPredicate(format: "label CONTAINS %@", "REWE")).count, 2)
        XCTAssertEqual(list.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Demo rent")).count, 0)
    }

    @MainActor
    func testRentExclusionWithLargestTextInDarkMode() {
        continueAfterFailure = false
        let appearance = XCUIDevice.shared.appearance
        XCUIDevice.shared.appearance = .dark
        defer { XCUIDevice.shared.appearance = appearance }
        let app = launch(largeText: true)
        let question = app.buttons[AccessibilityID.assistantThisMonth]
        reveal(question, in: app); question.tap()
        excludeRent(in: app)
        assertTotal("661.48", in: app)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Assistant-rent-exclusion-largest-text-dark"
        attachment.lifetime = .keepAlways
        add(attachment)
        let remove = app.buttons["Include this merchant"]
        reveal(remove, in: app, upward: false)
        remove.tap()
        assertTotal("1,711.48", in: app)
        XCTAssertFalse(app.staticTexts["Excluded merchant"].exists)
    }

    @MainActor
    private func excludeRent(in app: XCUIApplication) {
        let withoutRent = app.buttons["Without rent…"]
        reveal(withoutRent, in: app)
        withoutRent.tap()
        let rent = app.buttons["Demo rent"]
        reveal(rent, in: app)
        rent.tap()
        let excluded = app.staticTexts["Excluded merchant"]
        reveal(excluded, in: app)
        XCTAssertTrue(excluded.exists)
        let selectedMerchant = app.staticTexts["Demo rent"]
        reveal(selectedMerchant, in: app)
        XCTAssertTrue(selectedMerchant.exists)
    }

    @MainActor
    private func assertTotal(_ amount: String, in app: XCUIApplication) {
        let total = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS %@",
                                                        "Selected month net spending", amount)).firstMatch
        reveal(total, in: app)
        XCTAssertTrue(total.exists)
    }

    @MainActor
    private func reveal(_ element: XCUIElement, in app: XCUIApplication, upward: Bool = true) {
        for _ in 0..<18 {
            if element.isHittable { break }
            if element.exists, !element.frame.isEmpty {
                if element.frame.midY < app.frame.midY { app.swipeDown() } else { app.swipeUp() }
            } else if upward { app.swipeUp() } else { app.swipeDown() }
        }
        XCTAssertTrue(element.waitForExistence(timeout: 10))
        XCTAssertTrue(element.isHittable)
    }

    @MainActor
    private func launch(largeText: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        if largeText { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] }
        app.launch()
        XCTAssertTrue(app.buttons[AccessibilityID.loadDemo].waitForExistence(timeout: 15))
        app.buttons[AccessibilityID.loadDemo].tap()
        app.alerts.buttons["Load demo data"].tap()
        XCTAssertTrue(app.staticTexts["Demo data · stored on this device"].waitForExistence(timeout: 15))
        app.buttons[AccessibilityID.openAssistant].tap()
        return app
    }
}
