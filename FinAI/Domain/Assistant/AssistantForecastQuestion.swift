//
//  AssistantForecastQuestion.swift
//  FinAI
//
//  Created by Tommy on 31.12.26.
//

import Foundation

struct AssistantForecastQuestion {
    func resolve(_ question: String) -> AssistantQuery? {
        switch AssistantCategoryVocabulary.normalized(question) {
        case "how much more might i spend this month", "how much will i spend by the end of this month",
             "what payments are coming up this month", "upcoming payments", "month-end forecast",
             "скільки я ще витрачу до кінця місяця", "які платежі очікуються до кінця місяця",
             "скільки ще спишеться до кінця місяця", "прогноз витрат до кінця місяця",
             "сколько у меня ещё спишется до конца месяца", "сколько у меня еще спишется до конца месяца",
             "сколько я ещё потрачу до конца месяца", "сколько я еще потрачу до конца месяца",
             "какие платежи ожидаются до конца месяца", "прогноз расходов до конца месяца":
            AssistantQuery(kind: .monthForecast)
        default:
            nil
        }
    }
}
