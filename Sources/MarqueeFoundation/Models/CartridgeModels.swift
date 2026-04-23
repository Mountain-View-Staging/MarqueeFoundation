//
//  CartridgeModels.swift
//  MarqueeFoundation
//
//  Created by Dustin Nielson
//  Copyright 2026 Dustin Nielson
//
//  Core cartridge data models for consuming CartridgeGeneratorService.js output.
//  These models map directly to the schemaCartridge.json specification.
//
//  Version: 1.0.0
//  Schema Version: schemaCartridge.json (2026-02)
//

import Foundation

// MARK: - Cartridge (Root)

/// Self-contained deployment package for a single screen.
/// This is the root object returned from the cartridge API.
///
/// JSON Structure:
/// ```json
/// {
///   "id": 1769900000001,
///   "partitionId": 1760981255708,
///   "name": "Cartridge - Lobby Screen 01",
///   "_type": "cartridge",
///   "updated": 1769900000001,
///   "metaData": { ... }
/// }
/// ```
public struct Cartridge: Codable, Identifiable, Sendable {
    /// Unique cartridge identifier (matches Screen.id)
    public let id: Int64

    /// Project ID (DynamoDB partition key)
    public let partitionId: Int64

    /// Display name (derived from Screen name)
    public let name: String

    /// Entity type discriminator (always "cartridge")
    public let _type: String

    /// VERSION IDENTIFIER: Generation timestamp (Unix ms)
    /// Compare to cached version to detect updates
    public let updated: Int64

    /// Cartridge payload containing all content and configuration
    public let metaData: CartridgeMetaData

    // MARK: Memberwise Initializer

    public init(
        id: Int64,
        partitionId: Int64,
        name: String,
        _type: String,
        updated: Int64,
        metaData: CartridgeMetaData
    ) {
        self.id = id
        self.partitionId = partitionId
        self.name = name
        self._type = _type
        self.updated = updated
        self.metaData = metaData
    }

    // MARK: Computed Properties

    /// Version timestamp (alias for updated)
    public var version: Int64 { updated }

    /// Generation date
    public var generatedDate: Date {
        Date(timeIntervalSince1970: TimeInterval(updated) / 1000)
    }
}

// MARK: - CartridgeMetaData

/// Cartridge payload containing context, manifests, and schedule hierarchy.
public struct CartridgeMetaData: Codable, Sendable {
    /// Base URL for media server (e.g., "https://media.mvsmarquee.com")
    public let mediaLibraryPath: String

    /// Source Screen record ID
    public let screenId: Int64

    /// Screen code for device identification (e.g., "LB01")
    public let screenCode: String?

    /// Screen orientation - determines MediaFile variant selection
    public let orientation: Orientation

    /// Project timezone for time evaluation (IANA format)
    public let timezone: String

    /// Time format preference
    public let timeFormat: TimeFormat

    /// Project day boundaries
    public let days: [ProjectDay]?

    /// Generation timestamp (same as Cartridge.updated)
    public let generatedAt: Int64?

    /// Visual style preset identifier for consumer SessionSet rendering.
    /// Compound format: `"{aesthetic}::{colorMode}"` (e.g., `"salesforce::dark"`, `"default::light"`).
    /// Bare values without `"::"` delimiter are treated as `"{value}::dark"` for backward compatibility.
    /// Open-ended value set — initial presets: "default", "salesforce", "serviceNow".
    /// Consumers should fall back to `"default::dark"` for unrecognized values.
    public let aesthetic: String?

    /// Default logo configuration (portrait/landscape MediaFile IDs).
    /// Sourced from CartridgeConfigRecord.defaultLogo during V2 cartridge build.
    /// Used as fallback when a SessionSet doesn't provide its own logoMediaFileId.
    public let defaultLogo: OrientationPair?

    /// ASSET MANIFEST: All unique media files for offline playback
    public let mediaFiles: [MediaFileManifestEntry]

    /// SESSION MANIFEST: All unique session content
    public let sessions: [SessionManifestEntry]

    /// PRIMARY SCHEDULE from Screen.scheduledResources
    /// Sorted by timestamp ascending. Find most recent timestamp <= now.
    public let schedule: [ScheduleEntry]

    // MARK: Memberwise Initializer

    public init(
        mediaLibraryPath: String,
        screenId: Int64,
        screenCode: String? = nil,
        orientation: Orientation,
        timezone: String,
        timeFormat: TimeFormat,
        days: [ProjectDay]? = nil,
        generatedAt: Int64? = nil,
        aesthetic: String? = nil,
        defaultLogo: OrientationPair? = nil,
        mediaFiles: [MediaFileManifestEntry],
        sessions: [SessionManifestEntry],
        schedule: [ScheduleEntry]
    ) {
        self.mediaLibraryPath = mediaLibraryPath
        self.screenId = screenId
        self.screenCode = screenCode
        self.orientation = orientation
        self.timezone = timezone
        self.timeFormat = timeFormat
        self.days = days
        self.generatedAt = generatedAt
        self.aesthetic = aesthetic
        self.defaultLogo = defaultLogo
        self.mediaFiles = mediaFiles
        self.sessions = sessions
        self.schedule = schedule
    }
}

// MARK: - ScheduleEntry

/// Scheduled resource at the screen level.
/// Consumer finds most recent entry where timestamp <= now.
public struct ScheduleEntry: Codable, Sendable {
    /// Unix ms when this resource becomes active on screen
    public let timestamp: Int64?

    /// Resource type discriminator
    public let resourceType: ScheduleResourceType

    /// Present when resourceType === "playlist"
    public let playlist: ResolvedPlaylist?

    /// Present when resourceType === "demoStation"
    public let demoStation: ResolvedDemoStation?

    // MARK: Memberwise Initializer

    public init(
        timestamp: Int64?,
        resourceType: ScheduleResourceType,
        playlist: ResolvedPlaylist? = nil,
        demoStation: ResolvedDemoStation? = nil
    ) {
        self.timestamp = timestamp
        self.resourceType = resourceType
        self.playlist = playlist
        self.demoStation = demoStation
    }

    // MARK: Computed Properties

    /// Activation date (nil if no timestamp)
    public var activationDate: Date? {
        guard let ts = timestamp else { return nil }
        return Date(timeIntervalSince1970: TimeInterval(ts) / 1000)
    }
}

/// Resource type for schedule entries
public enum ScheduleResourceType: String, Codable, Sendable {
    case playlist
    case demoStation
}

// MARK: - ResolvedPlaylist

/// Playlist with resolved content items.
/// Items have directives for visibility control.
///
/// See: CARTRIDGE-GENERATOR-SPEC.md v2.3 §4.2
public struct ResolvedPlaylist: Codable, Sendable {
    /// Source Playlist record ID
    public let playlistId: Int64

    /// Playlist display name
    public let playlistName: String

    /// Player hint: randomize playback order of MediaSet items
    public let shuffle: Bool

    /// Player hint: enable seamless/gapless video playback transitions
    public let isSeamlessVideo: Bool

    /// Resolved content items (mediaItem or sessionSet)
    public let items: [ContentItem]

    // MARK: Memberwise Initializer

    public init(
        playlistId: Int64,
        playlistName: String,
        shuffle: Bool = false,
        isSeamlessVideo: Bool = false,
        items: [ContentItem]
    ) {
        self.playlistId = playlistId
        self.playlistName = playlistName
        self.shuffle = shuffle
        self.isSeamlessVideo = isSeamlessVideo
        self.items = items
    }
}

// MARK: - ResolvedDemoStation

/// DemoStation with branding layers and optional internal schedule.
///
/// Rendering order:
/// 1. Render base layer (background branding) - uses Screen orientation
/// 2. Evaluate internalSchedule to find active playlist
/// 3. Play active playlist items - uses pipOrientation (opposite of screen)
/// 4. Render overlay layer (foreground branding) - uses Screen orientation
///
/// See: CARTRIDGE-GENERATOR-SPEC.md v2.3 §4.3, §8.4
public struct ResolvedDemoStation: Codable, Sendable {
    /// Source DemoStation record ID
    public let demoStationId: Int64

    /// DemoStation display name
    public let demoStationName: String

    /// Background branding MediaFile ID (rendered behind content)
    public let baseLayerMediaFileId: Int64?

    /// Foreground branding MediaFile ID (transparent PNG, rendered above content)
    public let overlayLayerMediaFileId: Int64?

    /// PIP content orientation (opposite of screen orientation).
    /// Portrait screen → "landscape" PIP; Landscape screen → "portrait" PIP.
    /// Used to select correct MediaFile variant for playlist content in the PIP area.
    public let pipOrientation: String?

    /// Internal playlist schedule from DemoStation.library[]
    /// Find most recent startTime <= now. Empty = branding only.
    public let internalSchedule: [DemoStationScheduleEntry]

    // MARK: Memberwise Initializer

    public init(
        demoStationId: Int64,
        demoStationName: String,
        baseLayerMediaFileId: Int64? = nil,
        overlayLayerMediaFileId: Int64? = nil,
        pipOrientation: String? = nil,
        internalSchedule: [DemoStationScheduleEntry]
    ) {
        self.demoStationId = demoStationId
        self.demoStationName = demoStationName
        self.baseLayerMediaFileId = baseLayerMediaFileId
        self.overlayLayerMediaFileId = overlayLayerMediaFileId
        self.pipOrientation = pipOrientation
        self.internalSchedule = internalSchedule
    }
}

// MARK: - DemoStationScheduleEntry

/// Internal schedule entry within a DemoStation.
/// playlistId null = blank slot (branding only, no content).
public struct DemoStationScheduleEntry: Codable, Sendable {
    /// Unix ms when this playlist activates within DemoStation
    public let startTime: Int64?

    /// Playlist ID (null = blank slot where recordId was 0)
    public let playlistId: Int64?

    /// Playlist name (null if blank)
    public let playlistName: String?

    /// Resolved content items (empty if blank)
    public let items: [ContentItem]

    // MARK: Memberwise Initializer

    public init(
        startTime: Int64?,
        playlistId: Int64? = nil,
        playlistName: String? = nil,
        items: [ContentItem] = []
    ) {
        self.startTime = startTime
        self.playlistId = playlistId
        self.playlistName = playlistName
        self.items = items
    }

    // MARK: Computed Properties

    /// Whether this is a blank slot (branding only)
    public var isBlank: Bool {
        playlistId == nil || playlistId == 0
    }

    /// Activation date (nil if no startTime)
    public var activationDate: Date? {
        guard let ts = startTime else { return nil }
        return Date(timeIntervalSince1970: TimeInterval(ts) / 1000)
    }
}

// MARK: - ProjectDay

/// Project day boundary definition
public struct ProjectDay: Codable, Sendable {
    /// Day display name (e.g., "Day 1", "Conference Day")
    public let name: String?

    /// Current day string (e.g., "01/15/2026")
    public let currentDay: String?

    /// Day label
    public let label: String?

    /// Day boundary timestamps
    public let timestamps: ProjectDayTimestamps?

    // MARK: Memberwise Initializer

    public init(
        name: String?,
        currentDay: String? = nil,
        label: String? = nil,
        timestamps: ProjectDayTimestamps? = nil
    ) {
        self.name = name
        self.currentDay = currentDay
        self.label = label
        self.timestamps = timestamps
    }
}

/// Timestamps defining day boundaries
public struct ProjectDayTimestamps: Codable, Sendable {
    /// Start of day (Unix ms, 12:00 AM venue time)
    public let startOfDay: Int64?

    /// End of day (Unix ms, 11:59:59 PM venue time)
    public let endOfDay: Int64?

    // MARK: Memberwise Initializer

    public init(startOfDay: Int64?, endOfDay: Int64?) {
        self.startOfDay = startOfDay
        self.endOfDay = endOfDay
    }
}

// MARK: - JSON Decoding

extension Cartridge {
    /// Decode a Cartridge from JSON data
    public static func from(jsonData: Data) throws -> Cartridge {
        let decoder = JSONDecoder()
        return try decoder.decode(Cartridge.self, from: jsonData)
    }

    /// Decode a Cartridge from a JSON string
    public static func from(jsonString: String) throws -> Cartridge {
        guard let data = jsonString.data(using: .utf8) else {
            throw CartridgeError.invalidJSON("Failed to convert string to data")
        }
        return try from(jsonData: data)
    }
}

// MARK: - Errors

/// Cartridge-related errors
public enum CartridgeError: Error, LocalizedError, Sendable {
    case invalidJSON(String)
    case missingRequiredField(String)
    case invalidTimestamp(Int64)

    public var errorDescription: String? {
        switch self {
        case .invalidJSON(let message):
            return "Invalid JSON: \(message)"
        case .missingRequiredField(let field):
            return "Missing required field: \(field)"
        case .invalidTimestamp(let timestamp):
            return "Invalid timestamp: \(timestamp)"
        }
    }
}

// MARK: - Schedule Evaluation Helpers

extension CartridgeMetaData {
    /// Find the active schedule entry for a given timestamp.
    /// Returns the most recent entry where timestamp <= currentTime.
    ///
    /// - Parameter currentTime: Unix timestamp in milliseconds
    /// - Returns: Active ScheduleEntry or nil if none active
    public func activeScheduleEntry(at currentTime: Int64) -> ScheduleEntry? {
        // Filter entries with timestamps <= currentTime, sorted descending
        let active = schedule
            .filter { entry in
                guard let ts = entry.timestamp else { return true } // No timestamp = always active
                return ts <= currentTime
            }
            .sorted { (a, b) in
                let aTs = a.timestamp ?? 0
                let bTs = b.timestamp ?? 0
                return aTs > bTs
            }

        return active.first
    }

    /// Find a media file by ID in the manifest
    public func mediaFile(byId id: Int64) -> MediaFileManifestEntry? {
        mediaFiles.first { $0.mediaFileId == id }
    }

    /// Find a session by ID in the manifest
    public func session(byId id: Int64) -> SessionManifestEntry? {
        sessions.first { $0.sessionId == id }
    }
}

extension ResolvedDemoStation {
    /// Find the active internal schedule entry for a given timestamp.
    /// Returns the most recent entry where startTime <= currentTime.
    ///
    /// - Parameter currentTime: Unix timestamp in milliseconds
    /// - Returns: Active DemoStationScheduleEntry or nil if none active
    public func activeInternalEntry(at currentTime: Int64) -> DemoStationScheduleEntry? {
        let active = internalSchedule
            .filter { entry in
                guard let ts = entry.startTime else { return true }
                return ts <= currentTime
            }
            .sorted { (a, b) in
                let aTs = a.startTime ?? 0
                let bTs = b.startTime ?? 0
                return aTs > bTs
            }

        return active.first
    }
}
