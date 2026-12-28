//
//  CSVImportUITests.swift
//  FinAI
//
//  Created by Tommy on 26.09.26.
//

import XCTest

final class CSVImportUITests: XCTestCase {
    @MainActor
    func testPreviewCancelAndConfirmImport() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launchEnvironment["FINAI_TEST_CSV"] = "date,description,amount,currency,type\n2026-09-01,REWE MARKT 123,-12.50,EUR,expense\n2026-09-02,Test employer,1000,EUR,income\n2026-09-03,Invalid,bad,EUR,expense\n"
        app.launch()
        let accountName = app.textFields[AccessibilityID.importAccountName]
        XCTAssertTrue(accountName.waitForExistence(timeout: 15))
        accountName.tap()
        accountName.typeText("Test bank\n")
        let preview = app.buttons[AccessibilityID.previewImport]
        for _ in 0..<8 {
            if preview.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(preview.isHittable)
        preview.tap()
        XCTAssertTrue(app.navigationBars["Review import"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Selected transactions: 2"].exists)
        XCTAssertTrue(app.staticTexts["Rows with errors to skip: 1"].exists)
        let compact = app.switches[AccessibilityID.compactImportReview]
        XCTAssertEqual(compact.value as? String, "1")
        XCTAssertFalse(app.textFields["Merchant or payee"].firstMatch.exists)
        let details = app.buttons[AccessibilityID.importDetails(row: 2)]
        for _ in 0..<5 where !details.isHittable { app.swipeUp() }
        XCTAssertTrue(details.isHittable)
        details.tap()
        let merchant = app.textFields["Merchant or payee"].firstMatch
        for _ in 0..<5 {
            if merchant.isHittable { break }
            app.swipeUp()
        }
        XCTAssertEqual(merchant.value as? String, "REWE")
        merchant.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        merchant.typeText(" Market\n")
        XCTAssertEqual(merchant.value as? String, "REWE Market")
        let reviewNavigationBar = app.navigationBars["Review import"]
        for _ in 0..<8 {
            if compact.isHittable, compact.frame.minY > reviewNavigationBar.frame.maxY { break }
            app.swipeDown()
        }
        XCTAssertTrue(compact.isHittable)
        XCTAssertGreaterThan(compact.frame.minY, reviewNavigationBar.frame.maxY)
        let compactControl = app.collectionViews.cells
            .containing(.switch, identifier: AccessibilityID.compactImportReview)
            .switches.matching(NSPredicate(format: "label == ''")).firstMatch
        XCTAssertTrue(compactControl.isHittable)
        compactControl.tap()
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value == %@", "0"), object: compact
        )], timeout: 5), .completed)
        compactControl.tap()
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value == %@", "1"), object: compact
        )], timeout: 5), .completed)
        XCTAssertTrue(app.staticTexts["Selected transactions: 2"].exists)
        app.buttons[AccessibilityID.confirmSelectedImport].tap()
        app.alerts.buttons["Cancel"].tap()
        XCTAssertTrue(app.navigationBars["Review import"].exists)
        app.buttons[AccessibilityID.confirmSelectedImport].tap()
        app.alerts.buttons["Confirm import"].tap()
        XCTAssertTrue(app.navigationBars["Transactions"].waitForExistence(timeout: 10))
        // The tab appears before the post-import snapshot finishes loading.
        let list = app.collectionViews[AccessibilityID.transactionList]
        XCTAssertTrue(list.staticTexts["REWE Market"].waitForExistence(timeout: 10))
        XCTAssertTrue(list.staticTexts["Test employer"].waitForExistence(timeout: 10))
        app.tabBars.buttons["Home"].tap()
        app.buttons["Accounts"].tap()
        XCTAssertTrue(app.staticTexts["Test bank"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testSimilarDuplicateReviewAndKeepBoth() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launchEnvironment["FINAI_TEST_CSV"] = "date,description,amount,currency,type\n2026-09-01,REWE MARKT 123,-10,EUR,expense\n2026-09-02,rewe markt 123,-10,EUR,expense"
        app.launch()
        let account = app.textFields[AccessibilityID.importAccountName]
        XCTAssertTrue(account.waitForExistence(timeout: 15))
        account.tap()
        account.typeText("Test bank")
        app.keyboards.buttons["Done"].tap()
        let preview = app.buttons[AccessibilityID.previewImport]
        for _ in 0..<8 where !preview.isHittable { app.swipeUp() }
        XCTAssertTrue(preview.isHittable)
        preview.tap()
        XCTAssertTrue(app.navigationBars["Review import"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Selected transactions: 1"].exists)
        let decision = app.buttons[AccessibilityID.duplicateDecision(row: 3)]
        for _ in 0..<12 where !decision.isHittable { app.swipeUp() }
        XCTAssertTrue(decision.isHittable)
        XCTAssertTrue(app.staticTexts["Matches earlier import row 2"].exists)
        XCTAssertTrue(app.staticTexts["Same amount and a similar description within three days"].exists)
        XCTAssertEqual(decision.label, "Keep both transactions")
        decision.tap()
        XCTAssertEqual(decision.label, "Skip this transaction")
        app.buttons[AccessibilityID.confirmSelectedImport].tap()
        XCTAssertTrue(app.alerts.staticTexts["Selected: 2. Skipped: 0. Your source file will not be changed."].waitForExistence(timeout: 5))
        app.alerts.buttons["Confirm import"].tap()
        XCTAssertTrue(app.navigationBars["Transactions"].waitForExistence(timeout: 10))
        let list = app.collectionViews[AccessibilityID.transactionList]
        XCTAssertTrue(list.waitForExistence(timeout: 5))
        // Verify imported transactions through list rows rather than accessibility text nodes.
        XCTAssertTrue(list.cells.element(boundBy: 1).waitForExistence(timeout: 5))
        XCTAssertEqual(list.cells.count, 2)
        for row in list.cells.allElementsBoundByIndex {
            XCTAssertTrue(row.buttons.matching(NSPredicate(format: "label CONTAINS %@", "REWE")).firstMatch.exists)
        }
    }
}
