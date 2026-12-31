//
//  AssistantPaydayQuestion.swift
//  FinAI
//
//  Created by Tommy on 31.12.26.
//

struct AssistantPaydayQuestion {
    func matches(_ question: String) -> Bool {
        switch AssistantCategoryVocabulary.normalized(question) {
        case "how much can i spend until payday", "how much can i spend per day until payday",
             "budget until payday", "скільки я можу витрачати до зарплати", "бюджет до зарплати",
             "сколько я могу тратить до зарплаты", "сколько можно тратить в день до зарплаты",
             "бюджет до зарплаты":
            true
        default:
            false
        }
    }
}
