//
//  SessionSourceType.swift
//  MarqueeFoundation
//
//  External source provider for session data.
//

import Foundation

public enum SessionSourceType: String, Codable, Sendable, CaseIterable {
    case rainfocus = "rainfocus"
    case other = "other"

    public init(fromAPIValue value: String?) {
        guard let value = value else {
            self = .other
            return
        }

        if let match = SessionSourceType(rawValue: value) {
            self = match
        } else {
            MarqueeEnumLogger.logUnknownValue(value, forEnum: "SessionSourceType")
            self = .other
        }
    }

    public var description: String { rawValue }
}
