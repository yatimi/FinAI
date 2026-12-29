//
//  GeneratedAssistantQueryTests.swift
//  FinAI
//
//  Created by Tommy on 18.10.26.
//

import Foundation
import Testing
@testable import FinAI

struct GeneratedAssistantQueryTests {
    @Test func threeFullMonthsAndComparisonMustBothBeExplicit() throws {
        let total = GeneratedAssistantQuery(operation: .spending, period: .previousThreeFullMonths, merchant: "")
        let merchant = GeneratedAssistantQuery(operation: .merchant, period: .previousThreeFullMonths, merchant: "REWE")
        let comparison = GeneratedAssistantQuery(operation: .comparison, period: .previousThreeFullMonths, merchant: "")
        let current = GeneratedAssistantQuery(operation: .spending, period: .thisMonth, merchant: "")
        let explicit = "How much did I spend in the previous three full months?"
        #expect(try total.validated(question: explicit).period == .previousThreeFullMonths)
        #expect(try merchant.validated(question: "How much did I spend at REWE over the previous three full months?")
                == AssistantQuery(kind: .merchant, period: .previousThreeFullMonths, merchant: "REWE"))
        #expect(throws: AssistantError.unsupportedQuestion) { try current.validated(question: explicit) }
        #expect(throws: AssistantError.unsupportedQuestion) {
            try comparison.validated(question: explicit)
        }
        let request = "Compare spending in the previous three full months"
        #expect(try comparison.validated(question: request) == AssistantQuery(kind: .comparison, period: .previousThreeFullMonths))
        #expect(throws: AssistantError.unsupportedQuestion) { try total.validated(question: request) }
        #expect(throws: AssistantError.unsupportedQuestion) {
            try comparison.validated(question: request + " versus last month")
        }
        for question in ["Spending last three months", "Spending", "Spending last month",
                         "Spending over the previous three full months at REWE", "Spending last three full months in USD",
                         "Spending last three full months this month"] {
            #expect(throws: AssistantError.unsupportedQuestion) { try total.validated(question: question) }
        }
    }

    @Test func modelCannotBroadenTheQuestion() throws {
        let cafe = GeneratedAssistantQuery(operation: .merchant, period: .thisMonth, merchant: "Cafe")
        #expect(try cafe.validated(question: "Spending at Café").merchant == "Cafe")
        let family = GeneratedAssistantQuery(operation: .spending, period: .thisMonth, merchant: "", category: "family")
        #expect(throws: AssistantError.unsupportedQuestion) { try family.validated(question: "Spending at Family") }
        let groceries = GeneratedAssistantQuery(operation: .merchant, period: .thisMonth, merchant: "groceries")
        #expect(throws: AssistantError.unsupportedQuestion) { try groceries.validated(question: "Spending on groceries") }
        let total = GeneratedAssistantQuery(operation: .spending, period: .thisMonth, merchant: "")
        for text in ["How much did I spend in spring?", "How much did I spend at REWE this month?",
                     "Витрати навесні", "Витрати у REWE", "Compare this month with last month"] {
            #expect(throws: AssistantError.unsupportedQuestion) { try total.validated(question: text) }
        }
        let merchant = GeneratedAssistantQuery(operation: .merchant, period: .thisMonth, merchant: "REWE")
        for text in ["Spending on groceries at REWE", "Spending at REWE City", "Spending at REWE Total", "Spending at REWE2"] {
            #expect(throws: AssistantError.unsupportedQuestion) { try merchant.validated(question: text) }
        }
        #expect(try merchant.validated(question: "How much did I spend at REWE this month?").merchant == "REWE")
        let prior = GeneratedAssistantQuery(operation: .spending, period: .lastMonth, merchant: "")
        #expect(try prior.validated(question: "Spending last calendar month").period == .lastMonth)
    }

    @Test func modelCannotChooseAnotherPeriod() throws {
        let current = GeneratedAssistantQuery(operation: .spending, period: .thisMonth, merchant: "")
        let previous = GeneratedAssistantQuery(operation: .spending, period: .lastMonth, merchant: "")
        for question in ["Spending last month", "Витрати минулого місяця", "Расходы за прошлый месяц"] {
            #expect(throws: AssistantError.unsupportedQuestion) { try current.validated(question: question) }
            #expect(try previous.validated(question: question).period == .lastMonth)
        }
        for question in ["Spending", "Spending this month"] {
            #expect(throws: AssistantError.unsupportedQuestion) { try previous.validated(question: question) }
        }
        for question in ["Spending in March", "Spending last week", "Spending last three months",
                         "Витрати за 2025 рік", "Spending this month and last month"] {
            #expect(throws: AssistantError.unsupportedQuestion) { try current.validated(question: question) }
            #expect(throws: AssistantError.unsupportedQuestion) { try previous.validated(question: question) }
        }
        let comparison = GeneratedAssistantQuery(operation: .comparison, period: .thisMonth, merchant: "")
        #expect(try comparison.validated(question: "Compare this month with last month").period == .thisMonth)
    }

    @Test func structuredOutputIsValidatedBeforeUse() throws {
        let valid = GeneratedAssistantQuery(operation: .merchant, period: .lastMonth, merchant: " REWE ")
        #expect(try valid.validated(question: "Spending at REWE last month") == AssistantQuery(kind: .merchant, period: .lastMonth, merchant: "REWE"))
        #expect(throws: AssistantError.unsupportedQuestion) {
            try GeneratedAssistantQuery(operation: .unsupported, period: .thisMonth, merchant: "").validated(question: "Question")
        }
        #expect(throws: AssistantError.unsupportedQuestion) {
            try GeneratedAssistantQuery(operation: .spending, period: .unsupported, merchant: "").validated(question: "Question")
        }
        #expect(throws: AssistantError.unsupportedQuestion) {
            try GeneratedAssistantQuery(operation: .comparison, period: .thisMonth, merchant: "REWE").validated(question: "Question")
        }
        #expect(throws: AssistantError.unsupportedQuestion) {
            try GeneratedAssistantQuery(operation: .merchant, period: .thisMonth, merchant: " ").validated(question: "Question")
        }
    }

    @Test func inventedMerchantIsRejectedEvenWhenStructureIsValid() {
        #expect(throws: AssistantError.unsupportedQuestion) {
            try GeneratedAssistantQuery(operation: .merchant, period: .thisMonth, merchant: "Amazon")
                .validated(question: "How much did I spend at REWE?")
        }
    }

    @Test func oversizedGeneratedMerchantIsRejected() {
        let name = String(repeating: "a", count: 201)
        #expect(throws: AssistantError.unsupportedQuestion) {
            try GeneratedAssistantQuery(operation: .merchant, period: .thisMonth, merchant: name).validated(question: name)
        }
    }

    @Test func generatedCategoryMustBeExplicitAndCannotSilentlyDropExclusions() throws {
        let valid = GeneratedAssistantQuery(operation: .spending, period: .thisMonth, merchant: "", category: "groceries")
        #expect(try valid.validated(question: "Сколько потратил на продукты?").category == .groceries)
        for question in ["Spending on travel", "Spending on groceries and travel", "Spending on groceries without rent", "Spending on groceries, without, rent"] {
            #expect(throws: AssistantError.unsupportedQuestion) { try valid.validated(question: question) }
        }
        #expect(throws: AssistantError.unsupportedQuestion) {
            try GeneratedAssistantQuery(operation: .spending, period: .thisMonth, merchant: "").validated(question: "Spending on groceries")
        }
        #expect(throws: AssistantError.unsupportedQuestion) {
            try GeneratedAssistantQuery(operation: .spending, period: .thisMonth, merchant: "", category: "housing").validated(question: "Spending on rent")
        }
    }

    @Test func emptyOrOversizedQuestionsAreRejectedBeforeModelUse() async {
        let interpreter = OnDeviceQuestionInterpreter()
        for question in [" ", String(repeating: "a", count: 1_001)] {
            await #expect(throws: AssistantError.unsupportedQuestion) {
                try await interpreter.interpret(question, locale: Locale(identifier: "en_US"))
            }
        }
    }
}
