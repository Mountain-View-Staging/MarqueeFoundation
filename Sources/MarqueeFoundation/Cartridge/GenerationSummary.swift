//
//  GenerationSummary.swift
//  MarqueeFoundation
//
//  Cartridge generation result reporting.
//  See CARTRIDGE-GENERATOR-SPEC.md §9.4.
//

import Foundation

/// Summary of a cartridge generation operation.
public struct GenerationSummary: Codable, Sendable {
    public let success: Bool
    public let updated: Int64
    public let screenId: Int64
    public let screenName: String
    public let counts: RecordCounts
    public let skipped: [SkippedRecord]
    public let warnings: [String]

    public init(
        success: Bool,
        updated: Int64,
        screenId: Int64,
        screenName: String,
        counts: RecordCounts,
        skipped: [SkippedRecord] = [],
        warnings: [String] = []
    ) {
        self.success = success
        self.updated = updated
        self.screenId = screenId
        self.screenName = screenName
        self.counts = counts
        self.skipped = skipped
        self.warnings = warnings
    }

    /// Generation timestamp as Date.
    public var generatedDate: Date {
        Date(timeIntervalSince1970: TimeInterval(updated) / 1000)
    }
}

// MARK: - RecordCounts

/// Per-type record counts in a generated cartridge.
public struct RecordCounts: Codable, Sendable {
    public let records: Int
    public let playlists: Int
    public let demoStations: Int
    public let mediaSets: Int
    public let sessionSets: Int
    public let mediaFiles: Int
    public let sessions: Int

    public init(
        records: Int,
        playlists: Int,
        demoStations: Int,
        mediaSets: Int,
        sessionSets: Int,
        mediaFiles: Int,
        sessions: Int
    ) {
        self.records = records
        self.playlists = playlists
        self.demoStations = demoStations
        self.mediaSets = mediaSets
        self.sessionSets = sessionSets
        self.mediaFiles = mediaFiles
        self.sessions = sessions
    }
}

// MARK: - SkippedRecord

/// Information about a record that was skipped during generation.
public struct SkippedRecord: Codable, Sendable {
    public let type: String
    public let id: Int64
    public let reason: String

    public init(type: String, id: Int64, reason: String) {
        self.type = type
        self.id = id
        self.reason = reason
    }
}
