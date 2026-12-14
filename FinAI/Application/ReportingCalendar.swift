//
//  ReportingCalendar.swift
//  FinAI
//
//  Created by Tommy on 13.12.26.
//

import Foundation

enum ReportingCalendar {
    static func load(defaults: UserDefaults, deviceZone: TimeZone) -> Calendar {
        let key = "reportingTimeZone"
        if let identifier = defaults.string(forKey: key), let zone = TimeZone(identifier: identifier) {
            return calendar(in: zone)
        }
        // Keep the region identifier so historical DST rules apply to each booking day.
        defaults.set(deviceZone.identifier, forKey: key)
        return calendar(in: deviceZone)
    }

    static func calendar(in zone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }
}
