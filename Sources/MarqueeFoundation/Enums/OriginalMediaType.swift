//
//  OriginalMediaType.swift
//  MarqueeFoundation
//
//  Pre-conversion MIME types for media files converted from SVG or PDF.
//

import Foundation

public enum OriginalMediaType: String, Codable, Sendable, CaseIterable {
    case svgImage = "image/svg+xml"
    case pdf = "application/pdf"
    case other = "other"

    public init(fromAPIValue value: String?) {
        guard let value = value else {
            self = .other
            return
        }

        if let match = OriginalMediaType(rawValue: value) {
            self = match
        } else {
            MarqueeEnumLogger.logUnknownValue(value, forEnum: "OriginalMediaType")
            self = .other
        }
    }

    public var description: String { rawValue }
}
