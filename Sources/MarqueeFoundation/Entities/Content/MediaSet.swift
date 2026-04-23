//
//  MediaSet.swift
//  MarqueeFoundation
//
//  Ordered collection of MediaItems; defines playback sequence.
//  From schemaMediaSet.json.
//
//  Note: This is the canonical entity version (library contains MediaItem IDs).
//  The cartridge record version (MediaSetRecord) contains resolved MediaFile IDs.
//

import Foundation

// MARK: - MediaSet Entity

public struct MediaSet: MarqueeEntity {
    public let id: Int64
    public let partitionId: Int64
    public let name: String
    public let _type: String
    public let updated: Int64
    public let metaData: MediaSetMetaData

    public init(
        id: Int64,
        partitionId: Int64,
        name: String,
        _type: String = "mediaSet",
        updated: Int64,
        metaData: MediaSetMetaData
    ) {
        self.id = id
        self.partitionId = partitionId
        self.name = name
        self._type = _type
        self.updated = updated
        self.metaData = metaData
    }
}

// MARK: - MediaSetMetaData

public struct MediaSetMetaData: Codable, Sendable {
    /// Ordered MediaItem IDs (position IS playback order).
    public let library: [Int64]
    public let backingMediaItemId: Int64?
    public let tags: [String]?
    public let shuffle: Bool?
    public let chunkedVideo: Bool?

    public init(
        library: [Int64],
        backingMediaItemId: Int64? = nil,
        tags: [String]? = nil,
        shuffle: Bool? = false,
        chunkedVideo: Bool? = false
    ) {
        self.library = library
        self.backingMediaItemId = backingMediaItemId
        self.tags = tags
        self.shuffle = shuffle
        self.chunkedVideo = chunkedVideo
    }

    public var itemCount: Int { library.count }
    public var isEmpty: Bool { library.isEmpty }
}
