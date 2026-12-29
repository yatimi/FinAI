//
//  AssistantPeriodLabel.swift
//  FinAI
//
//  Created by Tommy on 29.12.26.
//

import SwiftUI

struct AssistantPeriodLabel: View {
    let interval: DateInterval
    let period: AssistantQuery.Period
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    @Environment(\.calendar) private var calendar

    var body: some View {
        if period == .previousThreeFullMonths {
            // The interval ends at the first instant of the following month.
            let lastDay = interval.end.addingTimeInterval(-1)
            let format = Date.IntervalFormatStyle(locale: locale, calendar: calendar, timeZone: timeZone)
                .day().month(.abbreviated).year()
            Text(verbatim: format.format(interval.start..<lastDay))
        } else {
            Text(interval.start, format: .dateTime.month(.wide).year())
        }
    }
}
