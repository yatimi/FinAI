//
//  GeneratedAssistantQuery.swift
//  FinAI
//
//  Created by Tommy on 18.10.26.
//

import Foundation
import FoundationModels

@Generable
struct GeneratedAssistantQuery: Sendable {
    @Generable
    enum Operation: Sendable { case spending, comparison, merchant, unsupported }
    @Generable
    enum Period: Sendable { case thisMonth, lastMonth, previousThreeFullMonths, unsupported }

    @Guide(description: "Use unsupported unless the entire question is supported. No partial answers.")
    var operation: Operation
    @Guide(description: "This month, last month or the previous three explicitly full calendar months. An omitted period means this month. Other periods are unsupported.")
    var period: Period
    @Guide(description: "Exact merchant name from the question for merchant spending only, otherwise an empty string.")
    var merchant: String

    @Guide(description: "For spending or comparison only, use one explicit category raw name from the supported list, otherwise an empty string. Rent is not housing.")
    var category: String = ""

    func validated(question: String) throws -> AssistantQuery {
        guard period != .unsupported, operation != .unsupported else { throw AssistantError.unsupportedQuestion }
        let tokens = Self.words(question)
        let scope = try removingPeriods(from: tokens)
        let name = merchant.trimmingCharacters(in: .whitespacesAndNewlines)
        let kind: AssistantQuery.Kind
        switch operation {
        case .spending: kind = .spending
        case .comparison: kind = .comparison
        case .merchant: kind = .merchant
        case .unsupported: throw AssistantError.unsupportedQuestion
        }
        guard name.count <= 200, kind == .merchant ? !name.isEmpty : name.isEmpty else {
            throw AssistantError.unsupportedQuestion
        }
        if kind == .merchant {
            guard question.range(of: name, options: [.caseInsensitive, .diacriticInsensitive]) != nil else {
                throw AssistantError.unsupportedQuestion
            }
        }
        if kind != .merchant, tokens.contains(where: { ["rent", "аренда", "аренду", "аренды", "оренда", "оренду", "оренди"].contains($0) }) {
            throw AssistantError.unsupportedQuestion
        }
        let categoryName = category.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedCategory: Category?
        if categoryName.isEmpty { resolvedCategory = nil }
        else {
            guard kind != .merchant, let value = Category(rawValue: categoryName),
                  AssistantCategoryVocabulary.categories.contains(value),
                  AssistantCategoryVocabulary.mentioned(in: question) == [value] else {
                throw AssistantError.unsupportedQuestion
            }
            resolvedCategory = value
        }
        if kind != .merchant, resolvedCategory == nil,
           !AssistantCategoryVocabulary.mentioned(in: question).isEmpty { throw AssistantError.unsupportedQuestion }
        guard matchesScope(scope, merchant: name, category: resolvedCategory) else {
            throw AssistantError.unsupportedQuestion
        }
        let selected: AssistantQuery.Period
        switch period {
        case .thisMonth: selected = .thisMonth
        case .lastMonth: selected = .lastMonth
        case .previousThreeFullMonths: selected = .previousThreeFullMonths
        case .unsupported: throw AssistantError.unsupportedQuestion
        }
        return AssistantQuery(kind: kind, period: selected,
                              merchant: name.isEmpty ? nil : name, category: resolvedCategory)
    }

    private static func words(_ text: String) -> [String] {
        text.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
    }

    /// Reject unaccounted-for words rather than running a broader financial query.
    private func matchesScope(_ tokens: [String], merchant: String, category: Category?) -> Bool {
        let locale = Locale(identifier: "en_US_POSIX")
        func folded(_ word: String) -> String {
            word.folding(options: .diacriticInsensitive, locale: locale)
        }
        var remaining = tokens
        func consume(_ phrase: String) -> Bool {
            let words = Self.words(phrase).map(folded)
            guard !words.isEmpty, let start = remaining.indices.first(where: { remaining[$0...].prefix(words.count).map(folded) == words }) else {
                return false
            }
            remaining.removeSubrange(start..<(start + words.count))
            return true
        }
        if operation == .merchant {
            let merchantWords = Self.words(merchant)
            if let at = tokens.firstIndex(of: "at") {
                guard tokens.dropFirst(at + 1).map(folded) == merchantWords.map(folded) else { return false }
            }
            guard !tokens.contains("on"), consume(merchant),
                  AssistantCategoryVocabulary.mentioned(in: remaining.joined(separator: " ")).isEmpty else {
                return false
            }
        } else {
            guard !tokens.contains("at") else { return false }
            if let category {
                guard AssistantCategoryVocabulary.aliases(for: category).contains(where: consume) else { return false }
            } else if tokens.contains("on") {
                return false
            }
        }
        let comparison: Set<String> = ["compare", "comparison", "compared", "versus", "vs", "порівняй",
                                       "порівняння", "порівняти", "сравни", "сравнение", "сравнить"]
        let spending: Set<String> = ["spend", "spent", "spending", "expenses", "витрати", "витратив",
                                    "витратила", "витрачено", "расходы", "потратил", "потратила", "потрачено"]
        let asksComparison = !comparison.isDisjoint(with: remaining)
        guard asksComparison == (operation == .comparison),
              asksComparison || !spending.isDisjoint(with: remaining) else { return false }
        let grammar: Set<String> = [
            "how", "much", "did", "do", "i", "my", "have", "what", "was", "is", "the", "total", "show", "me",
            "please", "for", "in", "on", "at", "with", "to", "скільки", "я", "на", "за", "у", "в", "з",
            "мої", "покажи", "сколько", "мои", "с"
        ]
        return remaining.allSatisfy { grammar.contains($0) || spending.contains($0) || comparison.contains($0) }
    }

    private func removingPeriods(from tokens: [String]) throws -> [String] {
        let current = ["this", "current", "цей", "цьому", "цього", "поточний", "поточному", "поточного",
                       "этот", "этом", "этого", "текущий", "текущем", "текущего"]
        let previous = ["last", "previous", "минулий", "минулому", "минулого", "попередній", "попередньому",
                        "попереднього", "прошлый", "прошлом", "прошлого", "предыдущий", "предыдущем", "предыдущего"]
        let months = ["month", "місяць", "місяці", "місяця", "месяц", "месяце", "месяца"]
        var requested: [Period] = []
        var scope: [String] = []
        var words = tokens[...]
        let phrases = AssistantPeriodQuestion.phrases.map(Self.words)
        while let token = words.first {
            if let phrase = phrases.first(where: { words.starts(with: $0) }) {
                guard operation != .comparison else { throw AssistantError.unsupportedQuestion }
                // Keep the period preposition out of the merchant name.
                let prepositions = ["over", "in", "for", "за"]
                let suffixLength = scope.last == "the" ? 2 : 1
                if scope.count >= suffixLength, prepositions.contains(scope[scope.count - suffixLength]) {
                    scope.removeLast(suffixLength)
                }
                requested.append(.previousThreeFullMonths)
                words.removeFirst(phrase.count)
                continue
            }
            words.removeFirst()
            if current.contains(token) || previous.contains(token) {
                if words.first == "calendar" { words.removeFirst() }
                guard let month = words.popFirst(), months.contains(month) else {
                    throw AssistantError.unsupportedQuestion
                }
                requested.append(previous.contains(token) ? .lastMonth : .thisMonth)
            } else {
                scope.append(token)
            }
        }
        if requested.count == 2, operation == .comparison, period == .thisMonth,
           requested.contains(.thisMonth), requested.contains(.lastMonth) {
            return scope
        }
        guard requested.count <= 1, period == (requested.first ?? .thisMonth) else {
            throw AssistantError.unsupportedQuestion
        }
        return scope
    }
}
