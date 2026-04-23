//
//  SessionSet.swift
//  MarqueeFoundation
//
//  Room/venue container with session time references.
//  From schemaSessionSet.json.
//
//  Note: SessionSet does NOT own directives. Visibility is controlled
//  by the Playlist that references this SessionSet.
//

import Foundation

// MARK: - SessionSet Entity

public struct SessionSet: MarqueeEntity {
    public let id: Int64
    public let partitionId: Int64
    public let name: String
    public let _type: String
    public let updated: Int64
    public let metaData: SessionSetMetaData

    public init(
        id: Int64,
        partitionId: Int64,
        name: String,
        _type: String = "sessionSet",
        updated: Int64,
        metaData: SessionSetMetaData
    ) {
        self.id = id
        self.partitionId = partitionId
        self.name = name
        self._type = _type
        self.updated = updated
        self.metaData = metaData
    }
}

// MARK: - SessionSetMetaData

public struct SessionSetMetaData: Codable, Sendable {
    public let sourceId: String?
    public let sourceName: String?
    public let settingsId: Int64?
    public let renderModes: [String]?
    public let duration: Int?
    public let backingMediaItemId: Int64?
    public let logoMediaItemId: Int64?
    public let library: [EntitySessionTimeReference]

    public init(
        library: [EntitySessionTimeReference],
        sourceId: String? = nil,
        sourceName: String? = nil,
        settingsId: Int64? = 0,
        renderModes: [String]? = ["simple"],
        duration: Int? = 8,
        backingMediaItemId: Int64? = nil,
        logoMediaItemId: Int64? = nil
    ) {
        self.library = library
        self.sourceId = sourceId
        self.sourceName = sourceName
        self.settingsId = settingsId
        self.renderModes = renderModes
        self.duration = duration
        self.backingMediaItemId = backingMediaItemId
        self.logoMediaItemId = logoMediaItemId
    }

    /// Resolved render modes as typed enums.
    public var resolvedRenderModes: [SessionRenderMode] {
        renderModes?.map { SessionRenderMode(fromAPIValue: $0) } ?? [.simple]
    }

    /// Effective display duration in seconds.
    public var effectiveDuration: Int { duration ?? 8 }
}

// MARK: - EntitySessionTimeReference
// Named EntitySessionTimeReference to distinguish from RecordModels.SessionTimeReference.
// Entity version supports both casing variants and field name variants from different import paths.

public struct EntitySessionTimeReference: Codable, Sendable {
    public let sessionTimeId: String?
    public let sessiontimeId: String?
    public let sessionId: Int64?
    public let sessionRecordId: Int64?
    public let sourceRoomId: String?
    public let sourceSessionId: String?
    public let startTime: Int64?
    public let endTime: Int64?

    public init(
        sessionTimeId: String? = nil,
        sessiontimeId: String? = nil,
        sessionId: Int64? = nil,
        sessionRecordId: Int64? = nil,
        sourceRoomId: String? = nil,
        sourceSessionId: String? = nil,
        startTime: Int64? = nil,
        endTime: Int64? = nil
    ) {
        self.sessionTimeId = sessionTimeId
        self.sessiontimeId = sessiontimeId
        self.sessionId = sessionId
        self.sessionRecordId = sessionRecordId
        self.sourceRoomId = sourceRoomId
        self.sourceSessionId = sourceSessionId
        self.startTime = startTime
        self.endTime = endTime
    }

    /// Resolved session time ID (handles both casing variants).
    public var resolvedSessionTimeId: String? {
        sessionTimeId ?? sessiontimeId
    }

    /// Resolved session record ID (handles both field name variants).
    public var resolvedSessionId: Int64? {
        sessionId ?? sessionRecordId
    }
}
