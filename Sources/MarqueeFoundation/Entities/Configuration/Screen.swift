//
//  Screen.swift
//  MarqueeFoundation
//
//  Physical display configuration; entry point for cartridge generation.
//  From schemaScreen.json.
//
//  Note: This is the canonical entity version (with metaData wrapper).
//  The cartridge record version is ScreenRecord (flattened).
//

import Foundation

// MARK: - Screen Entity

public struct Screen: MarqueeEntity {
    public let id: Int64
    public let partitionId: Int64
    public let name: String
    public let _type: String
    public let updated: Int64
    public let metaData: ScreenMetaData

    public init(
        id: Int64,
        partitionId: Int64,
        name: String,
        _type: String = "screen",
        updated: Int64,
        metaData: ScreenMetaData
    ) {
        self.id = id
        self.partitionId = partitionId
        self.name = name
        self._type = _type
        self.updated = updated
        self.metaData = metaData
    }
}

// MARK: - ScreenMetaData

public struct ScreenMetaData: Codable, Sendable {
    public let sourceId: Int64?
    public let screenCode: String
    public let tags: [String]?
    public let description: String?
    public let scheduledResources: [ScreenScheduledResource]
    public let orientation: String?
    public let notes: [String]?
    public let deviceType: String?
    public let resolution: ScreenResolution?

    public init(
        screenCode: String,
        scheduledResources: [ScreenScheduledResource],
        sourceId: Int64? = 0,
        tags: [String]? = nil,
        description: String? = nil,
        orientation: String? = "portrait",
        notes: [String]? = nil,
        deviceType: String? = nil,
        resolution: ScreenResolution? = nil
    ) {
        self.screenCode = screenCode
        self.scheduledResources = scheduledResources
        self.sourceId = sourceId
        self.tags = tags
        self.description = description
        self.orientation = orientation
        self.notes = notes
        self.deviceType = deviceType
        self.resolution = resolution
    }

    public var resolvedOrientation: Orientation {
        Orientation(fromAPIValue: orientation)
    }
}

// MARK: - ScreenScheduledResource

/// Scheduled content assignment on a Screen.
/// References a Playlist or DemoStation that becomes active at the given timestamp.
public struct ScreenScheduledResource: Codable, Sendable {
    public let resourceId: Int64
    public let _type: String
    public let timestamp: Int64

    public init(resourceId: Int64, _type: String, timestamp: Int64) {
        self.resourceId = resourceId
        self._type = _type
        self.timestamp = timestamp
    }

    public var resolvedResourceType: MainScheduleRecordType {
        MainScheduleRecordType(fromAPIValue: _type)
    }

    public var isPlaylist: Bool { _type == "playlist" }
    public var isDemoStation: Bool { _type == "demoStation" }

    public var activationDate: Date {
        Date(timeIntervalSince1970: TimeInterval(timestamp) / 1000)
    }
}

// MARK: - ScreenResolution

public struct ScreenResolution: Codable, Sendable, Equatable {
    public let width: Int
    public let height: Int

    public init(width: Int, height: Int) {
        self.width = width
        self.height = height
    }
}
