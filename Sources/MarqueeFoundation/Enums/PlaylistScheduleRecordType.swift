//
//  PlaylistScheduleRecordType.swift
//  MarqueeFoundation
//
//  Record type for playlist schedule items.
//

import Foundation

public enum PlaylistScheduleRecordType: String, Codable, Sendable, CaseIterable {
    case scheduledItem = "scheduledItem"
    case other = "other"

    public init(fromAPIValue value: String?) {
        guard let value = value else {
            self = .other
            return
        }

        if let match = PlaylistScheduleRecordType(rawValue: value) {
            self = match
        } else {
            MarqueeEnumLogger.logUnknownValue(value, forEnum: "PlaylistScheduleRecordType")
            self = .other
        }
    }

    public var description: String { rawValue }
}
