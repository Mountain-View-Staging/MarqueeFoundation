//
//  MediaFile.swift
//  MarqueeFoundation
//
//  Raw uploaded asset; S3 storage reference.
//  From schemaMediaFile.json.
//
//  Note: This is the canonical entity version (with metaData wrapper).
//  The cartridge record version is MediaFileRecord.
//

import Foundation

// MARK: - MediaFile Entity

public struct MediaFile: MarqueeEntity {
    public let id: Int64
    public let partitionId: Int64
    public let name: String
    public let _type: String
    public let updated: Int64
    public let metaData: MediaFileMetaData

    public init(
        id: Int64,
        partitionId: Int64,
        name: String,
        _type: String = "mediaFile",
        updated: Int64,
        metaData: MediaFileMetaData
    ) {
        self.id = id
        self.partitionId = partitionId
        self.name = name
        self._type = _type
        self.updated = updated
        self.metaData = metaData
    }
}

// MARK: - MediaFileMetaData

public struct MediaFileMetaData: Codable, Sendable {
    public let fileName: String
    public let thumbnailFileName: String?
    public let originalFileName: String?
    public let contentType: String
    public let dimensionData: MediaFileDimensionData
    public let duration: Double?
    public let hasTransparency: Bool?
    public let fileSize: Int64?
    public let uploadedAt: Int64?
    public let wasConverted: Bool?
    public let originalType: String?
    public let sourceDocument: String?

    public init(
        fileName: String,
        contentType: String,
        dimensionData: MediaFileDimensionData,
        thumbnailFileName: String? = nil,
        originalFileName: String? = nil,
        duration: Double? = 8.0,
        hasTransparency: Bool? = false,
        fileSize: Int64? = nil,
        uploadedAt: Int64? = nil,
        wasConverted: Bool? = false,
        originalType: String? = nil,
        sourceDocument: String? = nil
    ) {
        self.fileName = fileName
        self.contentType = contentType
        self.dimensionData = dimensionData
        self.thumbnailFileName = thumbnailFileName
        self.originalFileName = originalFileName
        self.duration = duration
        self.hasTransparency = hasTransparency
        self.fileSize = fileSize
        self.uploadedAt = uploadedAt
        self.wasConverted = wasConverted
        self.originalType = originalType
        self.sourceDocument = sourceDocument
    }

    // MARK: Computed

    public var resolvedContentType: MediaContentType {
        MediaContentType(fromAPIValue: contentType)
    }

    public var resolvedOriginalType: OriginalMediaType? {
        guard let originalType else { return nil }
        return OriginalMediaType(fromAPIValue: originalType)
    }

    public var isVideo: Bool { resolvedContentType.isVideo }
    public var isImage: Bool { resolvedContentType.isImage }
    public var effectiveDuration: Double { duration ?? 8.0 }
}

// MARK: - MediaFileDimensionData

public struct MediaFileDimensionData: Codable, Sendable, Equatable {
    public let width: Int
    public let height: Int
    public let orientation: String
    public let aspectRatio: Double?

    public init(width: Int, height: Int, orientation: String, aspectRatio: Double? = nil) {
        self.width = width
        self.height = height
        self.orientation = orientation
        self.aspectRatio = aspectRatio
    }

    public var resolvedOrientation: Orientation {
        Orientation(fromAPIValue: orientation)
    }

    public var calculatedAspectRatio: Double {
        guard height > 0 else { return 0 }
        return Double(width) / Double(height)
    }
}
