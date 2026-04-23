//
//  SessionSetRenderMode.swift
//  MarqueeFoundation
//
//  Render mode for session set display.
//  Authoritative source — MarqueeKit re-exports via @_exported import.
//

import Foundation

/// Session set presentation modes for consumer rendering.
///
/// Modes:
/// - `.focus`: Single session focused view
/// - `.simple`: Minimal session display
/// - `.info`: Detailed session info
/// - `.schedule`: Schedule/agenda view
/// - `.other`: Unknown/unsupported mode
public enum SessionRenderMode: String, Codable, Sendable, CaseIterable {
    case focus = "focus"
    case simple = "simple"
    case info = "info"
    case schedule = "schedule"
    case other = "other"

    public init(fromAPIValue value: String?) {
        guard let value = value else {
            self = .other
            return
        }

        if let match = SessionRenderMode(rawValue: value) {
            self = match
        } else {
            MarqueeEnumLogger.logUnknownValue(value, forEnum: "SessionRenderMode")
            self = .other
        }
    }

    public var description: String { rawValue }
}

/// Backward compatibility alias.
/// Previous versions used `SessionSetRenderMode` — now unified as `SessionRenderMode`.
public typealias SessionSetRenderMode = SessionRenderMode
