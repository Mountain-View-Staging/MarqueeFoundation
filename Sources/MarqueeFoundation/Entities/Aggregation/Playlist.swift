//
//  Playlist.swift
//  MarqueeFoundation
//
//  Content aggregation with SINGLE SOURCE OF DIRECTIVE AUTHORITY.
//  From schemaPlaylist.json.
//
//  Note: This is the canonical entity version (with metaData wrapper).
//  The cartridge record version is PlaylistRecord (flattened, directives use `directiveType`).
//  Entity directives use `_type` field; cartridge directives use `directiveType` field.
//

import Foundation

// MARK: - Playlist Entity

public struct Playlist: MarqueeEntity {
    public let id: Int64
    public let partitionId: Int64
    public let name: String
    public let _type: String
    public let updated: Int64
    public let metaData: PlaylistMetaData

    public init(
        id: Int64,
        partitionId: Int64,
        name: String,
        _type: String = "playlist",
        updated: Int64,
        metaData: PlaylistMetaData
    ) {
        self.id = id
        self.partitionId = partitionId
        self.name = name
        self._type = _type
        self.updated = updated
        self.metaData = metaData
    }
}

// MARK: - PlaylistMetaData

public struct PlaylistMetaData: Codable, Sendable {
    public let shortCode: String?
    public let tags: [String]?
    public let notes: [String]?
    public let shuffle: Bool?
    public let isSeamlessVideo: Bool?
    public let library: [EntityPlaylistLibraryEntry]

    public init(
        library: [EntityPlaylistLibraryEntry],
        shortCode: String? = nil,
        tags: [String]? = nil,
        notes: [String]? = nil,
        shuffle: Bool? = false,
        isSeamlessVideo: Bool? = false
    ) {
        self.library = library
        self.shortCode = shortCode
        self.tags = tags
        self.notes = notes
        self.shuffle = shuffle
        self.isSeamlessVideo = isSeamlessVideo
    }
}

// MARK: - EntityPlaylistLibraryEntry
// Named EntityPlaylistLibraryEntry to distinguish from RecordModels.PlaylistLibraryEntry.
// Entity version uses `_type` and `mediaItemId`; record version uses `resourceType` and `mediaFileId`.

/// A content resource entry in a Playlist's library.
/// Playlist is the SINGLE SOURCE OF DIRECTIVE AUTHORITY.
public struct EntityPlaylistLibraryEntry: Codable, Sendable, Identifiable {
    public let id: Int64
    public let resourceId: Int64
    public let _type: String
    public let directives: [PlaylistDirective]
    public let itemDirectives: [EntityItemDirectiveEntry]?

    public init(
        id: Int64,
        resourceId: Int64,
        _type: String,
        directives: [PlaylistDirective] = [],
        itemDirectives: [EntityItemDirectiveEntry]? = nil
    ) {
        self.id = id
        self.resourceId = resourceId
        self._type = _type
        self.directives = directives
        self.itemDirectives = itemDirectives
    }

    public var isMediaSet: Bool { _type == "mediaSet" }
    public var isSessionSet: Bool { _type == "sessionSet" }

    public var resolvedResourceType: PlaylistResourceType {
        PlaylistResourceType(fromAPIValue: _type)
    }
}

// MARK: - PlaylistDirective
// Uses `_type` field (entity/admin format).
// Distinct from CartridgeModels.Directive which uses `directiveType`.

public struct PlaylistDirective: Codable, Sendable, Identifiable {
    public let id: Int64
    public let _type: String
    public let timestamp: Int64
    public let onScreen: Bool

    public init(id: Int64, _type: String, timestamp: Int64, onScreen: Bool) {
        self.id = id
        self._type = _type
        self.timestamp = timestamp
        self.onScreen = onScreen
    }

    public var resolvedDirectiveType: DirectiveType {
        DirectiveType(fromAPIValue: _type)
    }

    public var isTakeover: Bool { _type == "takeover" }
    public var isStandard: Bool { _type == "standard" }

    public var activationDate: Date {
        Date(timeIntervalSince1970: TimeInterval(timestamp) / 1000)
    }
}

// MARK: - EntityItemDirectiveEntry
// Named EntityItemDirectiveEntry to distinguish from RecordModels.ItemDirectiveEntry.
// Entity version uses mediaItemId; cartridge version uses mediaFileId (resolved).

public struct EntityItemDirectiveEntry: Codable, Sendable {
    public let mediaItemId: Int64
    public let directives: [PlaylistDirective]

    public init(mediaItemId: Int64, directives: [PlaylistDirective]) {
        self.mediaItemId = mediaItemId
        self.directives = directives
    }
}
