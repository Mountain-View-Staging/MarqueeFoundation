//
//  DirectiveType.swift
//  MarqueeFoundation
//
//  Directive type for playlist item scheduling behavior.
//

import Foundation

public enum DirectiveType: String, Codable, Sendable, CaseIterable {
    case standard = "standard"
    case takeover = "takeover"
    case other = "other"

    public init(fromAPIValue value: String?) {
        guard let value = value else {
            self = .other
            return
        }

        if let match = DirectiveType(rawValue: value) {
            self = match
        } else {
            MarqueeEnumLogger.logUnknownValue(value, forEnum: "DirectiveType")
            self = .other
        }
    }

    public var description: String { rawValue }
}
