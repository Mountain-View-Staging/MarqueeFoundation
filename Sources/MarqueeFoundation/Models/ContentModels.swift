//
//  ContentModels.swift
//  MarqueeFoundation
//
//  Created by Dustin Nielson
//  Copyright 2026 Dustin Nielson
//
//  Content item models including directives and media file manifest entries.
//  These models handle the content within playlists from CartridgeGeneratorService.js output.
//
//  Version: 1.0.0
//  Schema Version: schemaCartridge.json, schemaDirective.json (2026-02)
//

import Foundation
import LoggingKit

// MARK: - ContentItem

/// Content item within a playlist.
/// Can be either a mediaItem (image/video) or sessionSet (conference sessions).
///
/// Use `subType` to determine which properties are populated:
/// - `.mediaItem`: uses `mediaFileId`, `duration`
/// - `.sessionSet`: uses `sessionSetId`, `sessionSetName`, `sessionTimes`, `brandingMediaFileId`
public struct ContentItem: Codable, Sendable {
    /// Content type discriminator
    public let subType: ContentSubType

    /// [mediaItem] Reference to mediaFiles[] manifest
    public let mediaFileId: Int64?

    /// [mediaItem] Display duration in seconds
    public let duration: Double?

    /// [mediaItem] Whether the media file has transparency
    public let hasTransparency: Bool?

    /// [mediaItem] Backing media file ID for transparent content
    public let backingMediaFileId: Int64?

    /// [mediaItem/chunkedVideo] Ordered MediaFile IDs for chunked video.
    /// When non-nil, all listed files are chunks of a single video.
    /// Consumer should use VideoMerge.compose() to merge them for seamless playback.
    /// The primary `mediaFileId` is set to the first chunk for backward compatibility.
    public let chunkedMediaFileIds: [Int64]?

    /// [sessionSet] Source SessionSet ID
    public let sessionSetId: Int64?

    /// [sessionSet] Room/venue name for display
    public let sessionSetName: String?

    /// [sessionSet] Presentation modes for consumer
    public let renderModes: [SessionRenderMode]?

    /// [sessionSet] Background branding MediaFile ID
    /// Resolution chain: SessionSet override → ProjectConfig fallback → nil
    public let brandingMediaFileId: Int64?

    /// [sessionSet] Logo MediaFile ID (brand logo composited over session text)
    /// Resolution chain: SessionSet.logoMediaItemId → ProjectConfig.defaultLogoMediaItemId → nil
    public let logoMediaFileId: Int64?

    /// [sessionSet] Session time slots with start/end times
    public let sessionTimes: [SessionTimeSlot]?

    /// Visibility directives (per-item for mediaItem, per-group for sessionSet)
    public let directives: [Directive]

    /// Provenance tracking for debugging
    public let origin: ContentOrigin?

    // MARK: Memberwise Initializer

    public init(
        subType: ContentSubType,
        mediaFileId: Int64? = nil,
        duration: Double? = nil,
        hasTransparency: Bool? = nil,
        backingMediaFileId: Int64? = nil,
        chunkedMediaFileIds: [Int64]? = nil,
        directives: [Directive] = [],
        sessionSetId: Int64? = nil,
        sessionSetName: String? = nil,
        renderModes: [SessionRenderMode]? = nil,
        sessionTimes: [SessionTimeSlot]? = nil,
        brandingMediaFileId: Int64? = nil,
        logoMediaFileId: Int64? = nil,
        origin: ContentOrigin? = nil
    ) {
        self.subType = subType
        self.mediaFileId = mediaFileId
        self.duration = duration
        self.hasTransparency = hasTransparency
        self.backingMediaFileId = backingMediaFileId
        self.chunkedMediaFileIds = chunkedMediaFileIds
        self.directives = directives
        self.sessionSetId = sessionSetId
        self.sessionSetName = sessionSetName
        self.renderModes = renderModes
        self.sessionTimes = sessionTimes
        self.brandingMediaFileId = brandingMediaFileId
        self.logoMediaFileId = logoMediaFileId
        self.origin = origin
    }

    // MARK: Computed Properties

    /// Unique identifier for this content item
    public var itemId: Int64 {
        mediaFileId ?? sessionSetId ?? 0
    }

    /// Whether this is a media item (image/video)
    public var isMediaItem: Bool {
        subType == .mediaItem
    }

    /// Whether this is a session set
    public var isSessionSet: Bool {
        subType == .sessionSet
    }

    /// Display duration with fallback default
    public var effectiveDuration: Double {
        duration ?? 8.0
    }

    /// Whether this is a chunked video that requires VideoMerge composition
    public var isChunkedVideo: Bool {
        chunkedMediaFileIds != nil && !(chunkedMediaFileIds?.isEmpty ?? true)
    }
}

/// Content type discriminator
public enum ContentSubType: String, Codable, Sendable {
    case mediaItem
    case sessionSet
}

// MARK: - Directive

/// Visibility control directive.
/// Consumer finds most recent timestamp <= currentTime.
///
/// Directive Types:
/// - `standard`: Normal show/hide control
/// - `takeover`: Exclusive full-screen display (filters out non-takeover items)
public struct Directive: Codable, Sendable {
    /// Directive ID (optional, for tracking)
    public let id: Int64?

    /// Unix timestamp in milliseconds when directive takes effect
    public let timestamp: Int64

    /// Visibility state: true = visible, false = hidden
    public let onScreen: Bool

    /// Directive type
    public let directiveType: DirectiveType

    // MARK: Memberwise Initializer

    public init(
        id: Int64? = nil,
        timestamp: Int64,
        onScreen: Bool,
        directiveType: DirectiveType = .standard
    ) {
        self.id = id
        self.timestamp = timestamp
        self.onScreen = onScreen
        self.directiveType = directiveType
    }

    // MARK: Computed Properties

    /// Whether this is a takeover directive
    public var isTakeover: Bool {
        directiveType == .takeover
    }

    /// Whether this is a standard directive
    public var isStandard: Bool {
        directiveType == .standard
    }

    /// Activation date
    public var activationDate: Date {
        Date(timeIntervalSince1970: TimeInterval(timestamp) / 1000)
    }
}

// MARK: - SessionTimeSlot

/// Session time slot within a SessionSet.
///
/// startTime/endTime act as "virtual directives" — session is active when:
///   startTime <= currentTime < endTime
///
/// Unlike MediaSet items which use explicit Directive arrays, sessions use
/// time-range-based visibility control. Use `isActive(at:)` to evaluate.
public struct SessionTimeSlot: Codable, Sendable {
    /// Reference to sessions[] manifest
    public let sessionId: Int64

    /// Unique time slot identifier
    public let sessionTimeId: String?

    /// Virtual directive start: session becomes active (Unix ms)
    public let startTime: Int64?

    /// Virtual directive end: session becomes inactive (Unix ms)
    public let endTime: Int64?

    // MARK: Memberwise Initializer

    public init(
        sessionId: Int64,
        sessionTimeId: String? = nil,
        startTime: Int64? = nil,
        endTime: Int64? = nil
    ) {
        self.sessionId = sessionId
        self.sessionTimeId = sessionTimeId
        self.startTime = startTime
        self.endTime = endTime
    }

    // MARK: Computed Properties

    /// Start date
    public var startDate: Date? {
        guard let ts = startTime else { return nil }
        return Date(timeIntervalSince1970: TimeInterval(ts) / 1000)
    }

    /// End date
    public var endDate: Date? {
        guard let ts = endTime else { return nil }
        return Date(timeIntervalSince1970: TimeInterval(ts) / 1000)
    }

    /// Check if session is active at the given timestamp
    public func isActive(at timestamp: Int64) -> Bool {
        let start = startTime ?? 0
        let end = endTime ?? Int64.max
        return timestamp >= start && timestamp < end
    }

    /// Duration in seconds (nil if times not set)
    public var durationSeconds: TimeInterval? {
        guard let start = startTime, let end = endTime else { return nil }
        return TimeInterval(end - start) / 1000
    }
}

// MARK: - ContentOrigin

/// Provenance tracking for content items.
/// Useful for debugging and tracing content back to source records.
public struct ContentOrigin: Codable, Sendable {
    public let playlistId: Int64?
    public let playlistName: String?
    public let mediaSetId: Int64?
    public let mediaItemId: Int64?
    public let mediaFileId: Int64?
    public let sessionSetId: Int64?

    // MARK: Memberwise Initializer

    public init(
        playlistId: Int64? = nil,
        playlistName: String? = nil,
        mediaSetId: Int64? = nil,
        mediaItemId: Int64? = nil,
        mediaFileId: Int64? = nil,
        sessionSetId: Int64? = nil
    ) {
        self.playlistId = playlistId
        self.playlistName = playlistName
        self.mediaSetId = mediaSetId
        self.mediaItemId = mediaItemId
        self.mediaFileId = mediaFileId
        self.sessionSetId = sessionSetId
    }
}

// MARK: - MediaFileManifestEntry

/// Media file entry in the asset manifest.
/// Consumer uses this to pre-fetch media for offline playback.
public struct MediaFileManifestEntry: Codable, Identifiable, Sendable {
    /// Lookup key (matches ContentItem.mediaFileId)
    public let mediaFileId: Int64

    /// S3 object key
    public let fileName: String?

    /// Full URL for download
    public let url: String?

    /// Thumbnail S3 object key
    public let thumbnailFileName: String?

    /// Thumbnail full URL
    public let thumbnailUrl: String?

    /// MIME type
    public let contentType: MediaContentType?

    /// Whether this media file has transparency (alpha channel)
    public let hasTransparency: Bool?

    /// File size in bytes
    public let fileSize: Int64?

    /// Width in pixels
    public let width: Int?

    /// Height in pixels
    public let height: Int?

    /// Default duration in seconds (for images) or actual duration (for videos)
    public let duration: Double?

    /// Last modified timestamp (Unix milliseconds).
    /// Used for cache invalidation: when a file is replaced at the same S3 key,
    /// the `updated` value changes, signaling consumer devices to re-download.
    public let updated: Int64?

    // MARK: Memberwise Initializer

    public init(
        mediaFileId: Int64,
        fileName: String?,
        url: String?,
        thumbnailFileName: String?,
        thumbnailUrl: String?,
        contentType: MediaContentType?,
        hasTransparency: Bool? = nil,
        fileSize: Int64?,
        width: Int?,
        height: Int?,
        duration: Double?,
        updated: Int64? = nil
    ) {
        self.mediaFileId = mediaFileId
        self.fileName = fileName
        self.url = url
        self.thumbnailFileName = thumbnailFileName
        self.thumbnailUrl = thumbnailUrl
        self.contentType = contentType
        self.hasTransparency = hasTransparency
        self.fileSize = fileSize
        self.width = width
        self.height = height
        self.duration = duration
        self.updated = updated
    }

    // MARK: Identifiable

    public var id: Int64 { mediaFileId }

    // MARK: Computed Properties

    /// Whether this is a video file
    public var isVideo: Bool {
        contentType == .mp4Video
    }

    /// Whether this is an image file
    public var isImage: Bool {
        contentType == .pngImage || contentType == .jpegImage
    }

    /// Calculated orientation based on dimensions
    public var orientation: Orientation? {
        guard let w = width, let h = height else { return nil }
        if w > h { return .landscape }
        if h > w { return .portrait }
        return .landscape // Square defaults to landscape
    }

    /// Aspect ratio (width / height)
    public var aspectRatio: Double? {
        guard let w = width, let h = height, h > 0 else { return nil }
        return Double(w) / Double(h)
    }

    /// Display duration with fallback
    public var effectiveDuration: Double {
        duration ?? 8.0
    }
}

// MARK: - Directive Evaluation Helpers

extension Array where Element == Directive {
    /// Find the most recent directive at or before the given timestamp.
    ///
    /// - Parameter timestamp: Current time in Unix milliseconds
    /// - Returns: Most recent applicable directive, or nil if none
    public func mostRecent(at timestamp: Int64) -> Directive? {
        self.filter { $0.timestamp <= timestamp }
            .sorted { $0.timestamp > $1.timestamp }
            .first
    }

    /// Find the most recent standard directive at or before the given timestamp.
    public func mostRecentStandard(at timestamp: Int64) -> Directive? {
        self.filter { $0.isStandard }
            .mostRecent(at: timestamp)
    }

    /// Find the most recent takeover directive at or before the given timestamp.
    public func mostRecentTakeover(at timestamp: Int64) -> Directive? {
        self.filter { $0.isTakeover }
            .mostRecent(at: timestamp)
    }

    /// Check if there's an active takeover at the given timestamp.
    public func hasActiveTakeover(at timestamp: Int64) -> Bool {
        guard let takeover = mostRecentTakeover(at: timestamp) else {
            return false
        }
        return takeover.onScreen
    }
}

extension ContentItem {
    /// Evaluate visibility of this item at the given timestamp.
    ///
    /// Rules:
    /// 1. If no directives, item is NOT visible (requires explicit onScreen directive)
    /// 2. Active takeover directive with onScreen=true = visible
    /// 3. Active standard directive with onScreen=true = visible
    /// 4. Otherwise = not visible
    ///
    /// - Parameter timestamp: Current time in Unix milliseconds
    /// - Returns: Tuple of (isViable, reason)
    public func evaluateVisibility(at timestamp: Int64) -> (isViable: Bool, reason: String) {
        // No directives = NOT visible (items require explicit onScreen directive)
        if directives.isEmpty {
            return (false, "no directives (requires onScreen)")
        }

        // Check takeover first
        if let takeover = directives.mostRecentTakeover(at: timestamp) {
            // Debug: log the takeover directive details
            let takeoverDirectives = directives.filter { $0.isTakeover }
            for d in takeoverDirectives {
                mlog.debug("  takeover directive: timestamp=\(d.timestamp), onScreen=\(d.onScreen), eval timestamp=\(timestamp)")
            }
            if takeover.onScreen {
                return (true, "active takeover directive")
            } else {
                return (false, "takeover directive is off-screen")
            }
        }

        // Check standard directive
        if let standard = directives.mostRecentStandard(at: timestamp) {
            if standard.onScreen {
                return (true, "standard directive")
            } else {
                return (false, "standard directive is off-screen")
            }
        }

        // No applicable directives (all in future)
        return (false, "no applicable directives (all in future)")
    }
}

// MARK: - SessionTimeSlot Helpers

extension Array where Element == SessionTimeSlot {
    /// Find the currently active session at the given timestamp.
    ///
    /// - Parameter timestamp: Current time in Unix milliseconds
    /// - Returns: Active session time slot, or nil if none active
    public func activeSession(at timestamp: Int64) -> SessionTimeSlot? {
        first { $0.isActive(at: timestamp) }
    }

    /// Find all sessions sorted by start time.
    public var sortedByStartTime: [SessionTimeSlot] {
        sorted { ($0.startTime ?? 0) < ($1.startTime ?? 0) }
    }

    /// Find the next upcoming session after the given timestamp.
    public func nextSession(after timestamp: Int64) -> SessionTimeSlot? {
        sortedByStartTime.first { ($0.startTime ?? 0) > timestamp }
    }

    /// Resolve all time slots to full session info using a lookup function.
    /// - Parameter lookup: Function to look up SessionManifestEntry by sessionId
    /// - Returns: Array of resolved sessions with time slot info
    public func resolve(using lookup: (Int64) -> SessionManifestEntry?) -> [ResolvedSessionTimeSlot] {
        compactMap { timeSlot in
            guard let session = lookup(timeSlot.sessionId) else { return nil }
            return ResolvedSessionTimeSlot(timeSlot: timeSlot, session: session)
        }
    }
}

// MARK: - Resolved Session Types

/// A SessionTimeSlot resolved to its full SessionManifestEntry.
/// Combines time slot scheduling with session content.
public struct ResolvedSessionTimeSlot: Sendable {
    /// The time slot with start/end times
    public let timeSlot: SessionTimeSlot

    /// The full session details
    public let session: SessionManifestEntry

    // MARK: Forwarded Properties

    /// Session ID
    public var sessionId: Int64 { session.sessionId }

    /// Session title
    public var title: String { session.name }

    /// Session abstract
    public var abstract: String? { session.abstract }

    /// Session presenters
    public var presenters: [Presenter]? { session.presenters }

    /// Primary presenter
    public var primaryPresenter: Presenter? { session.primaryPresenter }

    /// Start time (Unix ms)
    public var startTime: Int64? { timeSlot.startTime }

    /// End time (Unix ms)
    public var endTime: Int64? { timeSlot.endTime }

    /// Start date
    public var startDate: Date? { timeSlot.startDate }

    /// End date
    public var endDate: Date? { timeSlot.endDate }

    /// Duration in seconds
    public var durationSeconds: TimeInterval? { timeSlot.durationSeconds }

    // MARK: Status Methods

    /// Check if session is active at the given timestamp
    public func isActive(at timestamp: Int64) -> Bool {
        timeSlot.isActive(at: timestamp)
    }

    /// Get formatted display info
    public var displayInfo: SessionDisplayInfo {
        session.formattedForDisplay()
    }

    /// Create SessionTimeInfo for detailed state tracking
    public func timeInfo(at currentTime: Int64) -> SessionTimeInfo {
        SessionTimeInfo(session: session, timeSlot: timeSlot, currentTime: currentTime)
    }
}

// MARK: - ContentItem Session Resolution

extension ContentItem {
    /// Resolve all sessionTimes to full session details.
    /// Use this when displaying a sessionSet content item.
    ///
    /// - Parameter lookup: Function to look up SessionManifestEntry by sessionId
    /// - Returns: Array of resolved sessions, empty if not a sessionSet
    public func resolveSessionTimes(using lookup: (Int64) -> SessionManifestEntry?) -> [ResolvedSessionTimeSlot] {
        guard isSessionSet, let sessionTimes = sessionTimes else {
            return []
        }
        return sessionTimes.resolve(using: lookup)
    }

    /// Find the currently active session for this sessionSet.
    ///
    /// - Parameters:
    ///   - timestamp: Current time in Unix milliseconds
    ///   - lookup: Function to look up SessionManifestEntry by sessionId
    /// - Returns: The active resolved session, or nil if none active
    public func activeSession(at timestamp: Int64, using lookup: (Int64) -> SessionManifestEntry?) -> ResolvedSessionTimeSlot? {
        guard isSessionSet, let sessionTimes = sessionTimes else {
            return nil
        }

        guard let activeTimeSlot = sessionTimes.activeSession(at: timestamp) else {
            return nil
        }

        guard let session = lookup(activeTimeSlot.sessionId) else {
            return nil
        }

        return ResolvedSessionTimeSlot(timeSlot: activeTimeSlot, session: session)
    }

    /// Find the next upcoming session for this sessionSet.
    ///
    /// - Parameters:
    ///   - timestamp: Current time in Unix milliseconds
    ///   - lookup: Function to look up SessionManifestEntry by sessionId
    /// - Returns: The next upcoming resolved session, or nil if none
    public func nextSession(after timestamp: Int64, using lookup: (Int64) -> SessionManifestEntry?) -> ResolvedSessionTimeSlot? {
        guard isSessionSet, let sessionTimes = sessionTimes else {
            return nil
        }

        guard let nextTimeSlot = sessionTimes.nextSession(after: timestamp) else {
            return nil
        }

        guard let session = lookup(nextTimeSlot.sessionId) else {
            return nil
        }

        return ResolvedSessionTimeSlot(timeSlot: nextTimeSlot, session: session)
    }

    /// Get all sessions sorted by start time with status at given timestamp.
    ///
    /// - Parameters:
    ///   - timestamp: Current time for status calculation
    ///   - lookup: Function to look up SessionManifestEntry by sessionId
    /// - Returns: Array of sessions with current/upcoming/past status
    public func sessionSchedule(at timestamp: Int64, using lookup: (Int64) -> SessionManifestEntry?) -> SessionScheduleView {
        guard isSessionSet, let sessionTimes = sessionTimes else {
            return SessionScheduleView(current: nil, upcoming: [], past: [])
        }

        let resolved = sessionTimes.sortedByStartTime.resolve(using: lookup)

        var current: ResolvedSessionTimeSlot?
        var upcoming: [ResolvedSessionTimeSlot] = []
        var past: [ResolvedSessionTimeSlot] = []

        for session in resolved {
            if session.isActive(at: timestamp) {
                current = session
            } else if let start = session.startTime, start > timestamp {
                upcoming.append(session)
            } else {
                past.append(session)
            }
        }

        return SessionScheduleView(current: current, upcoming: upcoming, past: past)
    }
}

/// View of session schedule categorized by status
public struct SessionScheduleView: Sendable {
    /// Currently active session (nil if none)
    public let current: ResolvedSessionTimeSlot?

    /// Upcoming sessions sorted by start time
    public let upcoming: [ResolvedSessionTimeSlot]

    /// Past sessions
    public let past: [ResolvedSessionTimeSlot]

    // MARK: - Initialization

    public init(
        current: ResolvedSessionTimeSlot?,
        upcoming: [ResolvedSessionTimeSlot],
        past: [ResolvedSessionTimeSlot]
    ) {
        self.current = current
        self.upcoming = upcoming
        self.past = past
    }

    /// Whether there's an active session
    public var hasCurrentSession: Bool {
        current != nil
    }

    /// Whether there are upcoming sessions
    public var hasUpcomingSessions: Bool {
        !upcoming.isEmpty
    }

    /// Next session (current if active, otherwise first upcoming)
    public var nextToShow: ResolvedSessionTimeSlot? {
        current ?? upcoming.first
    }

    /// Total session count
    public var totalCount: Int {
        (current != nil ? 1 : 0) + upcoming.count + past.count
    }
}

// MARK: - Cartridge Session Resolution Convenience

/// Extension to make session lookups easier with cartridge context
extension ContentItem {
    /// Resolve session times using cartridge's session manifest.
    /// Convenience method that creates the lookup function from cartridge.
    ///
    /// - Parameter cartridgeMetaData: The cartridge metadata containing session manifest
    /// - Returns: Array of resolved sessions
    public func resolveSessionTimes(from cartridgeMetaData: CartridgeMetaData) -> [ResolvedSessionTimeSlot] {
        resolveSessionTimes { sessionId in
            cartridgeMetaData.session(byId: sessionId)
        }
    }

    /// Find active session using cartridge's session manifest.
    ///
    /// - Parameters:
    ///   - timestamp: Current time in Unix milliseconds
    ///   - cartridgeMetaData: The cartridge metadata containing session manifest
    /// - Returns: Active resolved session or nil
    public func activeSession(at timestamp: Int64, from cartridgeMetaData: CartridgeMetaData) -> ResolvedSessionTimeSlot? {
        activeSession(at: timestamp) { sessionId in
            cartridgeMetaData.session(byId: sessionId)
        }
    }

    /// Get session schedule using cartridge's session manifest.
    ///
    /// - Parameters:
    ///   - timestamp: Current time for status calculation
    ///   - cartridgeMetaData: The cartridge metadata containing session manifest
    /// - Returns: Categorized session schedule view
    public func sessionSchedule(at timestamp: Int64, from cartridgeMetaData: CartridgeMetaData) -> SessionScheduleView {
        sessionSchedule(at: timestamp) { sessionId in
            cartridgeMetaData.session(byId: sessionId)
        }
    }
}
