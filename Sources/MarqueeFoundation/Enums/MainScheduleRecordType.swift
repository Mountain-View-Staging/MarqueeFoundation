//
//  MainScheduleRecordType.swift
//  MarqueeFoundation
//
//  Record type for main schedule items.
//

import Foundation

public enum MainScheduleRecordType: String, Codable, Sendable, CaseIterable {
    case demoStation = "demoStation"
    case playlist = "playlist"
    case other = "other"

    public init(fromAPIValue value: String?) {
        guard let value = value else {
            self = .other
            return
        }

        if let match = MainScheduleRecordType(rawValue: value) {
            self = match
        } else {
            MarqueeEnumLogger.logUnknownValue(value, forEnum: "MainScheduleRecordType")
            self = .other
        }
    }

    public var description: String { rawValue }
}
