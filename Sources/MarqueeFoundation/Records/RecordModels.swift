//
//  RecordModels.swift
//  MarqueeFoundation
//
//  Created by Dustin Nielson
//  Copyright 2026 Dustin Nielson
//
//  V2 record types for the unified records[] API format.
//  Both the access-manager and cartridge Lambdas now return a flat
//  `records[]` array of typed objects discriminated by `_type`.
//
//  The consumer device processes all records through a single pipeline
//  regardless of source endpoint. MediaFile records from the access-manager
//  merge seamlessly with those from the cartridge response.
//
//  See: CARTRIDGE-GENERATOR-SPEC.md v2.3 §4 (Record Type Specifications)
//       CARTRIDGE-GENERATOR-SPEC.md v2.3 §10 (Consumer Processing Guide)
//
//  Version: 2.3.0
//  Schema Version: records-v2.3 (2026-02)
//
//  CHANGELOG (2.3.0):
//  - PlaylistRecord: added shuffle and isSeamlessVideo player hints (spec §4.2)
//  - MediaSetRecord: added shuffle player hint (spec §4.4)
//  - DemoStationRecord: added pipOrientation field (spec §4.3, §8.4)
//
//  CHANGELOG (2.1.0):
//  - ScheduledResource: _type → resourceType (matches spec §4.1)
//  - PlaylistLibraryEntry: _type → resourceType, removed non-spec id (matches spec §4.2)
//  - RecordDirective: _type → directiveType (matches spec §4.2 Directive interface)
//  - SessionRecord: flattened abstract/presenters/attributes (matches spec §4.7)
//  - ScreenRecord: added orientation and screenCode (matches spec §4.1)
//  - DemoStationLibraryEntry: added id field (matches spec §4.3)
//  - SessionTimeReference: startTime/endTime now required (matches spec §4.5)
//  - SessionSetRecord: removed hasTransparency (not in wire format)
//

import Foundation

// MARK: - Response Envelopes

/// V2 cartridge API response envelope.
///
/// ```
/// GET /api/cartridge/{projectId}/{screenId}
/// ```
///
/// The `updated` field serves as the application-level version.
/// Consumer compares `updated` against its cached version before processing.
public struct CartridgeRecordsResponse: Codable, Sendable {
    /// Cartridge version timestamp (Unix ms). Use for merge/cache decisions.
    public let updated: Int64

    /// Flat array of typed records. Process via `RecordStore.init(records:)`.
    public let records: [CartridgeRecord]
}

/// V2 access-manager response envelope.
///
/// ```
/// GET /api/access-manager/{accessCode}
/// ```
///
/// Contains a subset of records: 1× cartridgeConfig + N× mediaFile (defaults).
/// Screen-specific fields on cartridgeConfig are null from this endpoint.
public struct AccessManagerRecordsResponse: Codable, Sendable {
    /// Project ID for subsequent API calls
    public let projectId: Int64

    /// JWT token for authentication
    public let token: String

    /// Records array (cartridgeConfig + default mediaFile records)
    public let records: [CartridgeRecord]
}

// MARK: - CartridgeRecord (Polymorphic Decoder)

/// A single typed record from the `records[]` array.
/// Discriminated by `_type` field in JSON.
///
/// Record types delivered by each endpoint:
///
/// **Access-Manager:**
/// - 1× `.cartridgeConfig` (screen fields null)
/// - N× `.mediaFile` (defaults: background, backing, overlay — both orientations)
///
/// **Cartridge:**
/// - 1× `.cartridgeConfig` (screen fields populated)
/// - 1× `.screen`
/// - N× `.playlist`, `.demoStation`, `.mediaSet`, `.sessionSet`
/// - N× `.mediaFile` (all referenced files, including defaults)
/// - N× `.session`
public enum CartridgeRecord: Codable, Sendable {
    case cartridgeConfig(CartridgeConfigRecord)
    case screen(ScreenRecord)
    case playlist(PlaylistRecord)
    case demoStation(DemoStationRecord)
    case mediaSet(MediaSetRecord)
    case sessionSet(SessionSetRecord)
    case mediaFile(MediaFileRecord)
    case session(SessionRecord)
    case unknown(type: String, id: Int64?)

    // MARK: Decoding

    private enum PeekKeys: String, CodingKey {
        case _type, id
    }

    public init(from decoder: Decoder) throws {
        let peek = try decoder.container(keyedBy: PeekKeys.self)
        let typeString = try peek.decode(String.self, forKey: ._type)

        switch typeString {
        case "cartridgeConfig":
            self = .cartridgeConfig(try CartridgeConfigRecord(from: decoder))
        case "screen":
            self = .screen(try ScreenRecord(from: decoder))
        case "playlist":
            self = .playlist(try PlaylistRecord(from: decoder))
        case "demoStation":
            self = .demoStation(try DemoStationRecord(from: decoder))
        case "mediaSet":
            self = .mediaSet(try MediaSetRecord(from: decoder))
        case "sessionSet":
            self = .sessionSet(try SessionSetRecord(from: decoder))
        case "mediaFile":
            self = .mediaFile(try MediaFileRecord(from: decoder))
        case "session":
            self = .session(try SessionRecord(from: decoder))
        default:
            let id = try? peek.decode(Int64.self, forKey: .id)
            self = .unknown(type: typeString, id: id)
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .cartridgeConfig(let r): try r.encode(to: encoder)
        case .screen(let r):          try r.encode(to: encoder)
        case .playlist(let r):        try r.encode(to: encoder)
        case .demoStation(let r):     try r.encode(to: encoder)
        case .mediaSet(let r):        try r.encode(to: encoder)
        case .sessionSet(let r):      try r.encode(to: encoder)
        case .mediaFile(let r):       try r.encode(to: encoder)
        case .session(let r):         try r.encode(to: encoder)
        case .unknown:                break
        }
    }

    /// The record's ID (nil for unknown records without an id)
    public var id: Int64? {
        switch self {
        case .cartridgeConfig(let r): return r.id
        case .screen(let r):          return r.id
        case .playlist(let r):        return r.id
        case .demoStation(let r):     return r.id
        case .mediaSet(let r):        return r.id
        case .sessionSet(let r):      return r.id
        case .mediaFile(let r):       return r.id
        case .session(let r):         return r.id
        case .unknown(_, let id):     return id
        }
    }
}

// MARK: - CartridgeConfigRecord

/// Bridge record between access-manager and cartridge APIs.
/// Both endpoints produce an identical structure — consumer keeps the one
/// with the latest `updated` timestamp.
///
/// Screen-specific fields (`screenId`, `screenCode`, `orientation`) are null
/// when delivered by the access-manager (which doesn't know the device's screen).
///
/// See: CARTRIDGE-GENERATOR-SPEC.md v2.0 §3
public struct CartridgeConfigRecord: Codable, Sendable {
    public let id: Int64
    public let _type: String

    // ─── PROJECT CONTEXT ─────────────────────────────────────────────
    public let projectId: Int64
    public let projectName: String?
    public let mediaLibraryPath: String
    public let timeFormat: String
    public let aesthetic: String?
    public let timezone: String
    public let days: [RecordProjectDay]

    // ─── SCREEN CONTEXT (null from access-manager) ──────────────────
    public let screenId: Int64?
    public let screenCode: String?
    public let orientation: String?

    // ─── DEFAULT LAYERS — MediaFile IDs (both orientations) ─────────
    public let defaultBackground: OrientationPair
    public let defaultBacking: OrientationPair
    public let defaultOverlay: OrientationPair
    public let defaultLogo: OrientationPair

    // ─── VERSIONING ─────────────────────────────────────────────────
    public let generatedAt: Int64?
    public let updated: Int64
}

/// MediaFile ID pair for portrait/landscape orientations.
public struct OrientationPair: Codable, Sendable, Equatable {
    public let portrait: Int64?
    public let landscape: Int64?
}

/// Project day definition within a cartridgeConfig record.
public struct RecordProjectDay: Codable, Sendable {
    public let name: String
    public let currentDay: String?
    public let timestamps: RecordDayTimestamps
}

/// Day boundary timestamps.
/// NOTE: Event days may not align with calendar days (e.g., 6 AM to 2 AM).
public struct RecordDayTimestamps: Codable, Sendable {
    public let startOfDay: Int64
    public let endOfDay: Int64
}

// MARK: - ScreenRecord

/// Screen record — consumer's entry point for schedule evaluation (Level 1).
///
/// See: CARTRIDGE-GENERATOR-SPEC.md v2.0 §4.1
public struct ScreenRecord: Codable, Sendable {
    public let id: Int64
    public let _type: String
    public let name: String

    /// Screen orientation
    public let orientation: String

    /// Screen code for device identification
    public let screenCode: String

    /// Level 1 schedule — consumer evaluates "most recent timestamp <= now"
    public let scheduledResources: [ScheduledResource]
}

// MARK: - Resource Type Enums

/// Resource type for Screen schedule entries (Level 1)
public enum ScheduledResourceType: String, Codable, Sendable {
    case playlist
    case demoStation
}

/// Resource type for Playlist library entries (Level 3)
public enum PlaylistResourceType: String, Codable, Sendable, CaseIterable {
    case mediaSet
    case sessionSet
    case other = "other"

    public init(fromAPIValue value: String?) {
        guard let value = value else {
            self = .other
            return
        }
        if let match = PlaylistResourceType(rawValue: value) {
            self = match
        } else {
            MarqueeEnumLogger.logUnknownValue(value, forEnum: "PlaylistResourceType")
            self = .other
        }
    }
}

/// A scheduled resource entry on a Screen.
/// Timestamps are Unix ms (pass-through from admin, no conversion needed).
///
/// IMPORTANT: Uses `resourceType` (not `_type`). Lambda transforms admin-side
/// `_type: "scheduledItem"` / `recordId` into `resourceType` / `resourceId`.
public struct ScheduledResource: Codable, Sendable {
    /// Unix ms when this resource becomes active
    public let timestamp: Int64

    /// Resource type: playlist or demoStation
    public let resourceType: ScheduledResourceType

    /// ID of the referenced Playlist or DemoStation record
    public let resourceId: Int64
}

// MARK: - PlaylistRecord

/// Playlist record — consumer walks `library[]` at runtime to build playback sequence.
///
/// See: CARTRIDGE-GENERATOR-SPEC.md v2.3 §4.2
public struct PlaylistRecord: Codable, Sendable {
    public let id: Int64
    public let _type: String
    public let name: String

    /// Player hint: randomize playback order of MediaSet items (pass-through from admin)
    public let shuffle: Bool?

    /// Player hint: enable seamless/gapless video playback (pass-through from admin)
    public let isSeamlessVideo: Bool?

    public let library: [PlaylistLibraryEntry]
}

/// A content resource entry within a Playlist's library.
/// The Playlist is the SINGLE SOURCE OF DIRECTIVE AUTHORITY.
///
/// IMPORTANT: Uses `resourceType` (not `_type`). Lambda transforms from admin format.
public struct PlaylistLibraryEntry: Codable, Sendable {
    /// ID of the referenced MediaSet or SessionSet record
    public let resourceId: Int64

    /// Resource type: mediaSet or sessionSet
    public let resourceType: PlaylistResourceType

    /// Time-based visibility directives for this resource.
    /// Timestamps are Unix ms (Lambda converts from dayIndex + minutes).
    public let directives: [RecordDirective]

    /// Per-item directive overrides for MediaSet resources.
    /// Empty array for sessionSet entries.
    public let itemDirectives: [ItemDirectiveEntry]
}

/// Per-item directive override for a specific MediaFile within a MediaSet.
public struct ItemDirectiveEntry: Codable, Sendable {
    public let mediaFileId: Int64
    public let directives: [RecordDirective]
}

/// Scheduling directive in the records format.
///
/// IMPORTANT: Uses `directiveType` (not `_type`). Lambda renames from admin format.
/// The admin schema (schemaDirective.json) uses `_type`, but the cartridge output
/// uses `directiveType` to avoid collision with the record-level `_type` discriminator.
///
/// See: CARTRIDGE-GENERATOR-SPEC.md v2.0 §4.2, §7
public struct RecordDirective: Codable, Sendable {
    /// Directive type: "standard" or "takeover"
    public let directiveType: String

    /// Unix ms when this directive takes effect
    public let timestamp: Int64

    /// Visibility state: true = visible, false = hidden
    public let onScreen: Bool

    /// Convert to the existing Directive type used by PlaylistManager
    public func toDirective() -> Directive {
        Directive(
            id: nil,
            timestamp: timestamp,
            onScreen: onScreen,
            directiveType: directiveType == "takeover" ? .takeover : .standard
        )
    }
}

// MARK: - MediaSetRecord

/// Ordered collection of MediaFile references — position IS playback order.
///
/// `library[]` contains MediaFile IDs (not MediaItem IDs). Lambda resolves
/// MediaItem → MediaFile based on Screen orientation.
///
/// See: CARTRIDGE-GENERATOR-SPEC.md v2.3 §4.4
public struct MediaSetRecord: Codable, Sendable {
    public let id: Int64
    public let _type: String
    public let name: String

    /// Player hint: randomize playback order (pass-through from admin)
    public let shuffle: Bool?

    /// Player hint: items are chunks of a single video — merge for seamless playback
    public let chunkedVideo: Bool?

    public let library: [Int64]
    public let backingMediaFileId: Int64?
}

// MARK: - SessionSetRecord

/// Room/venue container with references to scheduled Sessions.
///
/// SessionSet content is inherently transparent (text over content). Consumer
/// should always treat SessionSet items as transparent — no `hasTransparency`
/// field is transmitted on the wire.
///
/// NOTE: SessionSet does NOT own directives. Visibility is controlled by
/// the Playlist library entry's directives.
///
/// See: CARTRIDGE-GENERATOR-SPEC.md v2.0 §4.5
public struct SessionSetRecord: Codable, Sendable {
    public let id: Int64
    public let _type: String
    public let name: String

    /// Display rendering modes (focus | simple | info | schedule)
    public let renderModes: [SessionRenderMode]

    /// Default display duration in seconds when cycling through sessions
    public let duration: Double

    /// Backing layer MediaFile ID (always needed — inherently transparent content)
    public let backingMediaFileId: Int64?

    /// Logo layer MediaFile ID (brand logo composited over session text content)
    public let logoMediaFileId: Int64?

    /// Session time references — consumer derives "current session" at runtime
    public let library: [SessionTimeReference]
}

/// Reference to a Session's time slot within a SessionSet.
///
/// SessionTimeReference acts as a "virtual directive" — the startTime/endTime
/// fields implicitly control session visibility without explicit Directive objects.
/// Consumer evaluates "current session" at runtime by finding entries where:
///   startTime <= currentTime < endTime
///
/// This differs from MediaSet items which use explicit Directive arrays.
/// The trade-off is simpler session scheduling at the cost of less flexibility
/// (no takeover mode, no priority stacking).
///
/// See: CARTRIDGE-GENERATOR-SPEC.md v2.0 §4.5
public struct SessionTimeReference: Codable, Sendable {
    /// Unique identifier for this time slot within the session
    public let sessionTimeId: String

    /// Reference to sessions[] manifest entry
    public let sessionId: Int64

    /// Virtual directive start: session becomes active (Unix ms)
    public let startTime: Int64

    /// Virtual directive end: session becomes inactive (Unix ms)
    public let endTime: Int64
}

// MARK: - DemoStationRecord

/// Multi-layer display station with backing/overlay and internal playlist schedule.
///
/// Rendering stack (bottom to top):
/// 1. Backing layer (backingMediaFileId)
/// 2. Content from active playlist (uses pipOrientation, opposite of screen)
/// 3. Overlay layer (overlayMediaFileId)
///
/// See: CARTRIDGE-GENERATOR-SPEC.md v2.3 §4.3, §8.4
public struct DemoStationRecord: Codable, Sendable {
    public let id: Int64
    public let _type: String
    public let name: String
    public let backingMediaFileId: Int64?
    public let overlayMediaFileId: Int64?

    /// PIP content orientation (opposite of screen orientation).
    /// Portrait screen → "landscape" PIP; Landscape screen → "portrait" PIP.
    public let pipOrientation: String?

    public let library: [DemoStationLibraryEntry]
}

/// Internal schedule entry within a DemoStation.
/// See: CARTRIDGE-GENERATOR-SPEC.md v2.0 §4.3
public struct DemoStationLibraryEntry: Codable, Sendable {
    /// Schedule entry ID
    public let id: Int64

    /// Unix ms when this playlist activates
    public let startTime: Int64

    /// Playlist record ID. 0 = blank slot (branding only).
    public let resourceId: Int64
}

// MARK: - MediaFileRecord

/// Media file record with full metadata.
/// Both endpoints produce identical shapes — consumer deduplicates by `id`.
///
/// See: CARTRIDGE-GENERATOR-SPEC.md v2.0 §4.6
public struct MediaFileRecord: Codable, Sendable {
    public let id: Int64
    public let _type: String
    public let fileName: String
    public let url: String
    public let thumbnailFileName: String?
    public let thumbnailUrl: String?
    public let contentType: String
    public let hasTransparency: Bool
    public let width: Int?
    public let height: Int?
    public let duration: Double?
    public let fileSize: Int64?
    public let updated: Int64?

    /// Convert to the existing MediaFileManifestEntry type used downstream.
    public func toManifestEntry() -> MediaFileManifestEntry {
        MediaFileManifestEntry(
            mediaFileId: id,
            fileName: fileName,
            url: url,
            thumbnailFileName: thumbnailFileName,
            thumbnailUrl: thumbnailUrl,
            contentType: MediaContentType(rawValue: contentType),
            hasTransparency: hasTransparency,
            fileSize: fileSize,
            width: width,
            height: height,
            duration: duration,
            updated: updated
        )
    }
}

// MARK: - SessionRecord

/// Session content record — fields are flat (not wrapped in metaData).
/// Lambda unwraps `session.metaData.*` to top-level during generation.
///
/// See: CARTRIDGE-GENERATOR-SPEC.md v2.0 §4.7
public struct SessionRecord: Codable, Sendable {
    public let id: Int64
    public let _type: String
    public let name: String
    public let abstract: String?
    public let presenters: [RecordPresenter]?
    public let attributes: [RecordSessionAttribute]?

    /// Convert to the existing SessionManifestEntry type used downstream.
    /// Wraps flat fields back into SessionMetaData for backward compatibility.
    public func toManifestEntry() -> SessionManifestEntry {
        let metaData = SessionMetaData(
            abstract: abstract,
            presenters: presenters?.map { $0.toPresenter() },
            attributes: attributes?.map { $0.toAttribute() }
        )
        return SessionManifestEntry(
            id: id,
            name: name,
            metaData: metaData
        )
    }
}

/// Presenter information within a Session record.
public struct RecordPresenter: Codable, Sendable {
    public let fullName: String
    public let firstName: String?
    public let lastName: String?
    public let title: String?
    public let company: String?
    public let photoURL: String?

    public func toPresenter() -> Presenter {
        Presenter(
            fullName: fullName,
            firstName: firstName,
            lastName: lastName,
            title: title,
            company: company,
            photoURL: photoURL
        )
    }
}

/// Session attribute key-value pair.
public struct RecordSessionAttribute: Codable, Sendable {
    public let attribute: String
    public let value: String

    public func toAttribute() -> SessionAttribute {
        SessionAttribute(
            attribute: attribute,
            value: value
        )
    }
}

// MARK: - JSON Decoding Helpers

extension CartridgeRecordsResponse {
    public static func from(jsonData: Data) throws -> CartridgeRecordsResponse {
        try JSONDecoder().decode(CartridgeRecordsResponse.self, from: jsonData)
    }

    public static func from(jsonString: String) throws -> CartridgeRecordsResponse {
        guard let data = jsonString.data(using: .utf8) else {
            throw RecordStoreError.invalidJSON("Failed to convert string to data")
        }
        return try from(jsonData: data)
    }
}

extension AccessManagerRecordsResponse {
    public static func from(jsonData: Data) throws -> AccessManagerRecordsResponse {
        try JSONDecoder().decode(AccessManagerRecordsResponse.self, from: jsonData)
    }

    public static func from(jsonString: String) throws -> AccessManagerRecordsResponse {
        guard let data = jsonString.data(using: .utf8) else {
            throw RecordStoreError.invalidJSON("Failed to convert string to data")
        }
        return try from(jsonData: data)
    }
}

// MARK: - Errors

public enum RecordStoreError: Error, LocalizedError, Sendable {
    case invalidJSON(String)
    case missingRecord(type: String, id: Int64)
    case missingCartridgeConfig
    case missingScreen
    case resolutionFailed(String)

    public var errorDescription: String? {
        switch self {
        case .invalidJSON(let message):
            return "Invalid JSON: \(message)"
        case .missingRecord(let type, let id):
            return "Missing \(type) record with id \(id)"
        case .missingCartridgeConfig:
            return "No cartridgeConfig record found in records[]"
        case .missingScreen:
            return "No screen record found in records[]"
        case .resolutionFailed(let message):
            return "Resolution failed: \(message)"
        }
    }
}
