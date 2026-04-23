//
//  MediaItem.swift
//  MarqueeFoundation
//
//  Orientation abstraction container; central product of Media Manager.
//  From schemaMediaItem.json.
//
//  MediaItem bridges portrait and landscape MediaFile variants.
//  The cartridge generator resolves this indirection — MediaItems
//  do not exist in the cartridge output.
//

import Foundation

// MARK: - MediaItem Entity

public struct MediaItem: MarqueeEntity {
    public let id: Int64
    public let partitionId: Int64
    public let name: String
    public let _type: String
    public let updated: Int64
    public let metaData: MediaItemMetaData

    public init(
        id: Int64,
        partitionId: Int64,
        name: String,
        _type: String = "mediaItem",
        updated: Int64,
        metaData: MediaItemMetaData
    ) {
        self.id = id
        self.partitionId = partitionId
        self.name = name
        self._type = _type
        self.updated = updated
        self.metaData = metaData
    }
}

// MARK: - MediaItemMetaData

public struct MediaItemMetaData: Codable, Sendable {
    public let portraitMediaFileId: Int64?
    public let landscapeMediaFileId: Int64?
    public let systemGenerated: Bool?
    public let tags: [String]?

    public init(
        portraitMediaFileId: Int64? = nil,
        landscapeMediaFileId: Int64? = nil,
        systemGenerated: Bool? = false,
        tags: [String]? = nil
    ) {
        self.portraitMediaFileId = portraitMediaFileId
        self.landscapeMediaFileId = landscapeMediaFileId
        self.systemGenerated = systemGenerated
        self.tags = tags
    }

    /// Select the appropriate MediaFile ID for a given orientation.
    /// Falls back to the other orientation if the preferred is nil.
    public func mediaFileId(for orientation: Orientation) -> Int64? {
        switch orientation {
        case .portrait:
            return portraitMediaFileId ?? landscapeMediaFileId
        case .landscape:
            return landscapeMediaFileId ?? portraitMediaFileId
        default:
            return landscapeMediaFileId ?? portraitMediaFileId
        }
    }

    /// Whether at least one orientation has a MediaFile assigned.
    public var hasMediaFile: Bool {
        portraitMediaFileId != nil || landscapeMediaFileId != nil
    }
}
