//
//  ProjectConfig.swift
//  MarqueeFoundation
//
//  Consumer-facing configuration defaults; URL resolution; project defaults.
//  From schemaProjectConfig.json.
//
//  Note: This is the canonical entity version (with metaData wrapper).
//  The access-manager response version is AccessManagerProjectConfig.
//

import Foundation

// MARK: - ProjectConfig Entity

public struct ProjectConfig: MarqueeEntity {
    public let id: Int64
    public let partitionId: Int64
    public let name: String
    public let _type: String
    public let updated: Int64
    public let metaData: ProjectConfigMetaData

    public init(
        id: Int64,
        partitionId: Int64,
        name: String,
        _type: String = "projectConfig",
        updated: Int64,
        metaData: ProjectConfigMetaData
    ) {
        self.id = id
        self.partitionId = partitionId
        self.name = name
        self._type = _type
        self.updated = updated
        self.metaData = metaData
    }
}

// MARK: - ProjectConfigMetaData

public struct ProjectConfigMetaData: Codable, Sendable {
    public let projectId: Int64
    public let mediaLibraryPath: String
    public let timeFormat: String?
    public let aesthetic: String?
    public let defaultBackgroundMediaItemId: Int64?
    public let defaultBackingMediaItemId: Int64?
    public let defaultOverlayMediaItemId: Int64?
    public let defaultLogoMediaItemId: Int64?

    public init(
        projectId: Int64,
        mediaLibraryPath: String,
        timeFormat: String? = "12hr",
        aesthetic: String? = "default::dark",
        defaultBackgroundMediaItemId: Int64? = nil,
        defaultBackingMediaItemId: Int64? = nil,
        defaultOverlayMediaItemId: Int64? = nil,
        defaultLogoMediaItemId: Int64? = nil
    ) {
        self.projectId = projectId
        self.mediaLibraryPath = mediaLibraryPath
        self.timeFormat = timeFormat
        self.aesthetic = aesthetic
        self.defaultBackgroundMediaItemId = defaultBackgroundMediaItemId
        self.defaultBackingMediaItemId = defaultBackingMediaItemId
        self.defaultOverlayMediaItemId = defaultOverlayMediaItemId
        self.defaultLogoMediaItemId = defaultLogoMediaItemId
    }

    // MARK: Computed

    /// Resolved time display preference.
    public var resolvedTimeDisplay: TimeDisplay {
        TimeDisplay(fromAPIValue: timeFormat)
    }

    /// Construct a media file URL from a filename.
    /// Pattern: `{mediaLibraryPath}/{partitionId}/{fileName}`
    public func mediaURL(partitionId: Int64, fileName: String) -> String {
        "\(mediaLibraryPath)/\(partitionId)/\(fileName)"
    }
}
