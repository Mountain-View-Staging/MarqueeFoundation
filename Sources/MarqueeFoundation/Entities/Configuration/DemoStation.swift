//
//  DemoStation.swift
//  MarqueeFoundation
//
//  Branding layers + internal playlist schedule.
//  From schemaDemoStation.json and schemaScheduledItem.json.
//
//  Note: This is the canonical entity version (with metaData wrapper).
//  The cartridge record version is DemoStationRecord (flattened, resolved MediaFile IDs).
//

import Foundation

// MARK: - DemoStation Entity

public struct DemoStation: MarqueeEntity {
    public let id: Int64
    public let partitionId: Int64
    public let name: String
    public let _type: String
    public let updated: Int64
    public let metaData: DemoStationMetaData

    public init(
        id: Int64,
        partitionId: Int64,
        name: String,
        _type: String = "demoStation",
        updated: Int64,
        metaData: DemoStationMetaData
    ) {
        self.id = id
        self.partitionId = partitionId
        self.name = name
        self._type = _type
        self.updated = updated
        self.metaData = metaData
    }
}

// MARK: - DemoStationMetaData

public struct DemoStationMetaData: Codable, Sendable {
    public let backingMediaItemId: Int64?
    public let overlayMediaItemId: Int64?
    public let library: [ScheduledItem]

    public init(
        library: [ScheduledItem],
        backingMediaItemId: Int64? = nil,
        overlayMediaItemId: Int64? = nil
    ) {
        self.library = library
        self.backingMediaItemId = backingMediaItemId
        self.overlayMediaItemId = overlayMediaItemId
    }
}

// MARK: - ScheduledItem
// Embedded schedule entry for DemoStation internal playlist schedule.
// From schemaScheduledItem.json.

public struct ScheduledItem: Codable, Sendable, Identifiable {
    public let id: Int64
    /// Playlist ID. 0 = blank/branding only (no content).
    public let recordId: Int64
    public let _type: String
    public let startTime: Int64

    public init(
        id: Int64,
        recordId: Int64,
        _type: String = "scheduledItem",
        startTime: Int64
    ) {
        self.id = id
        self.recordId = recordId
        self._type = _type
        self.startTime = startTime
    }

    /// Whether this is a blank slot (no playlist content, branding only).
    public var isBlank: Bool { recordId == 0 }

    /// Activation date.
    public var activationDate: Date {
        Date(timeIntervalSince1970: TimeInterval(startTime) / 1000)
    }
}
