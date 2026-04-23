//
//  TimeDisplay.swift
//  MarqueeFoundation
//
//  Time format preference for display (12-hour vs 24-hour).
//

import Foundation

public enum TimeDisplay: String, Codable, Sendable, CaseIterable {
    case time24hour = "24hr"
    case time12hour = "12hr"
    case other = "other"

    public init(fromAPIValue value: String?) {
        guard let value = value else {
            self = .other
            return
        }

        if let match = TimeDisplay(rawValue: value) {
            self = match
        } else {
            MarqueeEnumLogger.logUnknownValue(value, forEnum: "TimeDisplay")
            self = .other
        }
    }

    public var description: String { rawValue }
}
