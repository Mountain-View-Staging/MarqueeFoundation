//
//  RecordType.swift
//  MarqueeFoundation
//
//  General record type identifier for entity classification.
//

import Foundation

public enum RecordType: String, Codable, Sendable, CaseIterable {
    case project = "project"
    case contentSet = "contentSet"
    case sessionSet = "sessionSet"
    case linkSet = "linkSet"
    case session = "session"
    case other = "other"

    public init(fromAPIValue value: String?) {
        guard let value = value else {
            self = .other
            return
        }

        if let match = RecordType(rawValue: value) {
            self = match
        } else {
            MarqueeEnumLogger.logUnknownValue(value, forEnum: "RecordType")
            self = .other
        }
    }

    public var description: String { rawValue }
}
