//
//  TimeModels.swift
//  MarqueeFoundation
//
//  Time-related data models for event scheduling and synthetic time calculation.
//

import Foundation

// MARK: - EventTimestamps

/// Represents start and end timestamps for an event day
public struct EventTimestamps: Codable, Equatable, Sendable {
    /// Start of day in Unix milliseconds
    public let startOfDay: Int64
    /// End of day in Unix milliseconds
    public let endOfDay: Int64

    public init(startOfDay: Int64, endOfDay: Int64) {
        self.startOfDay = startOfDay
        self.endOfDay = endOfDay
    }
}

// MARK: - EventDay

/// Represents a single event day with date and time boundaries
public struct EventDay: Codable, Equatable, Sendable {
    /// Date in format "M/D/YYYY"
    public let currentDay: String
    /// Start and end timestamps for this day
    public let timestamps: EventTimestamps

    public init(currentDay: String, timestamps: EventTimestamps) {
        self.currentDay = currentDay
        self.timestamps = timestamps
    }
}

// MARK: - EventTimeData

/// Complete event configuration with days and timezone
public struct EventTimeData: Codable, Equatable, Sendable {
    /// Array of event days
    public let days: [EventDay]
    /// IANA timezone identifier (e.g., "America/Chicago")
    public let timezone: String

    public init(days: [EventDay], timezone: String) {
        self.days = days
        self.timezone = timezone
    }
}

// MARK: - SyntheticTimeResult

/// Result of synthetic time calculation
public struct SyntheticTimeResult: Equatable, Sendable {
    /// Synthetic timestamp in Unix milliseconds
    public let syntheticTime: Int64

    /// Real/actual timestamp in Unix milliseconds
    public let realTime: Int64

    /// Synthetic time in ISO 8601 format with event timezone
    public let syntheticTimeString: String

    /// Real time in ISO 8601 format with local timezone
    public let realTimeString: String

    public init(
        syntheticTime: Int64,
        realTime: Int64,
        syntheticTimeString: String,
        realTimeString: String
    ) {
        self.syntheticTime = syntheticTime
        self.realTime = realTime
        self.syntheticTimeString = syntheticTimeString
        self.realTimeString = realTimeString
    }
}

// MARK: - SyntheticTimeError

/// Errors that can occur during synthetic time calculation
public enum SyntheticTimeError: LocalizedError, Sendable {
    case emptyDaysArray
    case invalidTimezone(String)
    case invalidDateFormat(String)
    case missingRequiredField(String)
    case invalidTimestamp

    public var errorDescription: String? {
        switch self {
        case .emptyDaysArray:
            return "Event days array is empty"
        case .invalidTimezone(let tz):
            return "Invalid timezone identifier: \(tz)"
        case .invalidDateFormat(let date):
            return "Invalid date format in currentDay: \(date)"
        case .missingRequiredField(let field):
            return "Missing required field: \(field)"
        case .invalidTimestamp:
            return "Invalid timestamp value"
        }
    }
}
