//
//  PlaylistModels.swift
//  MarqueeFoundation
//
//  Created by Dustin Nielson
//  Copyright 2026 Dustin Nielson
//
//  Playlist model types extracted from PlaylistManager.swift.
//  Contains result types, content snapshot, and branding info structures.
//
//  Version: 3.2.0
//

import Foundation

// MARK: - PlaylistCurrentItemResult

/// Result returned by getCurrentItem
public struct PlaylistCurrentItemResult: Sendable {
    /// The selected content item ID (mediaFileId or sessionSetId)
    public let itemId: Int64

    /// The subType of the item
    public let subType: ContentSubType

    /// Current rotation index (0-based)
    public let rotationIndex: Int

    /// Total number of viable items at this timestamp
    public let totalViableItems: Int

    /// The timestamp used for selection
    public let timestamp: Int64

    /// Reason this item was selected
    public let viabilityReason: String

    /// The full content item (for session resolution)
    public let contentItem: ContentItem?

    // MARK: - Duration Hint Constants

    /// Default fallback duration in seconds when no duration is specified.
    /// MediaItems should always have a duration, so this is a safety fallback.
    public static let defaultDuration: Double = 8.0

    // MARK: - Duration Hint

    /// Suggested duration in seconds before requesting next content.
    ///
    /// This duration hint tells the consumer app when to request its next content item.
    /// The consumer app should use this as a baseline but may adjust based on its
    /// rendering requirements.
    ///
    /// ## MediaItems
    /// For media items (images/videos), this is the display duration configured in
    /// the admin console. The consumer app should display the media for this duration
    /// then request the next item.
    ///
    /// ## SessionSets
    /// For session sets, this is a base duration hint. The consumer app may generate
    /// multiple pages/views from the session data (e.g., current session, upcoming
    /// sessions, speaker details). In this case, the app should calculate total
    /// display time based on its pagination:
    ///
    /// ```swift
    /// // Example: SessionSet with 3 generated pages, 5 seconds per page
    /// let numberOfPages = 3
    /// let perPageDuration = 5.0
    /// let totalDisplayTime = Double(numberOfPages) * perPageDuration
    /// // Or use: suggestedDuration * numberOfPages
    /// ```
    ///
    /// ## Fallback
    /// Returns 8.0 seconds if no duration is specified. This should rarely occur
    /// as MediaItems are required to have a duration in the admin console.
    ///
    /// - Returns: Duration in seconds
    public var suggestedDuration: Double {
        contentItem?.effectiveDuration ?? Self.defaultDuration
    }

    // MARK: Computed Properties

    /// Whether this is a media item
    public var isMediaItem: Bool {
        subType == .mediaItem
    }

    /// Whether this is a session set
    public var isSessionSet: Bool {
        subType == .sessionSet
    }

    /// Media file ID (for mediaItem subType)
    public var mediaFileId: Int64? {
        isMediaItem ? itemId : nil
    }

    /// Session set ID (for sessionSet subType)
    public var sessionSetId: Int64? {
        isSessionSet ? itemId : nil
    }

    /// Session times from content item (for sessionSet subType)
    public var sessionTimes: [SessionTimeSlot]? {
        contentItem?.sessionTimes
    }

    /// Branding media file ID (for sessionSet subType)
    public var brandingMediaFileId: Int64? {
        contentItem?.brandingMediaFileId
    }

    /// Session set name (for sessionSet subType)
    public var sessionSetName: String? {
        contentItem?.sessionSetName
    }

    /// Render modes for sessionSet presentation (focus, simple, info, schedule)
    public var renderModes: [SessionRenderMode]? {
        contentItem?.renderModes
    }

    /// Chunked video media file IDs (nil if not chunked video)
    public var chunkedMediaFileIds: [Int64]? {
        contentItem?.chunkedMediaFileIds
    }

    /// Whether this is a chunked video item
    public var isChunkedVideo: Bool {
        contentItem?.isChunkedVideo ?? false
    }
}

// MARK: - PlaylistCurrentItemResult Session Resolution

extension PlaylistCurrentItemResult {
    /// Resolve session times to full session details.
    /// Use this when displaying a sessionSet content item.
    ///
    /// - Parameter cartridgeMetaData: The cartridge metadata containing session manifest
    /// - Returns: Array of resolved sessions, empty if not a sessionSet or no content item
    public func resolveSessionTimes(from cartridgeMetaData: CartridgeMetaData) -> [ResolvedSessionTimeSlot] {
        contentItem?.resolveSessionTimes(from: cartridgeMetaData) ?? []
    }

    /// Find the currently active session for this sessionSet.
    ///
    /// - Parameters:
    ///   - timestamp: Current time in Unix milliseconds
    ///   - cartridgeMetaData: The cartridge metadata containing session manifest
    /// - Returns: The active resolved session, or nil if none active
    public func activeSession(at timestamp: Int64, from cartridgeMetaData: CartridgeMetaData) -> ResolvedSessionTimeSlot? {
        contentItem?.activeSession(at: timestamp, from: cartridgeMetaData)
    }

    /// Get session schedule using cartridge's session manifest.
    ///
    /// - Parameters:
    ///   - timestamp: Current time for status calculation
    ///   - cartridgeMetaData: The cartridge metadata containing session manifest
    /// - Returns: Categorized session schedule view
    public func sessionSchedule(at timestamp: Int64, from cartridgeMetaData: CartridgeMetaData) -> SessionScheduleView {
        contentItem?.sessionSchedule(at: timestamp, from: cartridgeMetaData) ?? SessionScheduleView(current: nil, upcoming: [], past: [])
    }
}

// MARK: - ActivePlaylistContent

/// Active playlist content with optional DemoStation branding
public struct ActivePlaylistContent: Sendable {
    /// Active playlist (nil if branding-only DemoStation)
    public let playlist: ResolvedPlaylist?

    /// DemoStation info (nil if direct playlist)
    public let demoStation: ResolvedDemoStation?

    /// Background branding MediaFile ID (from DemoStation)
    public let baseLayerMediaFileId: Int64?

    /// Overlay branding MediaFile ID (from DemoStation)
    public let overlayLayerMediaFileId: Int64?

    // MARK: - Initialization

    public init(
        playlist: ResolvedPlaylist?,
        demoStation: ResolvedDemoStation?,
        baseLayerMediaFileId: Int64?,
        overlayLayerMediaFileId: Int64?
    ) {
        self.playlist = playlist
        self.demoStation = demoStation
        self.baseLayerMediaFileId = baseLayerMediaFileId
        self.overlayLayerMediaFileId = overlayLayerMediaFileId
    }

    /// Whether this is a DemoStation
    public var isDemoStation: Bool {
        demoStation != nil
    }

    /// Whether this has branding layers
    public var hasBranding: Bool {
        baseLayerMediaFileId != nil || overlayLayerMediaFileId != nil
    }

    /// Whether there's actual content to play (not just branding)
    public var hasContent: Bool {
        guard let playlist = playlist else { return false }
        return !playlist.items.isEmpty
    }
}

// MARK: - Cartridge ActivePlaylistContent Convenience

extension Cartridge {
    /// Get the currently active playlist at the given timestamp.
    /// Handles both direct playlists and DemoStation internal schedules.
    ///
    /// - Parameter timestamp: Current time in Unix milliseconds
    /// - Returns: Tuple of (playlist, isDemoStation branding info) or nil
    public func activePlaylistContent(at timestamp: Int64) -> ActivePlaylistContent? {
        guard let entry = metaData.activeScheduleEntry(at: timestamp) else {
            return nil
        }

        switch entry.resourceType {
        case .playlist:
            guard let playlist = entry.playlist else { return nil }
            return ActivePlaylistContent(
                playlist: playlist,
                demoStation: nil,
                baseLayerMediaFileId: nil,
                overlayLayerMediaFileId: nil
            )

        case .demoStation:
            guard let demoStation = entry.demoStation else { return nil }
            guard let internalEntry = demoStation.activeInternalEntry(at: timestamp) else {
                // Branding only (no active playlist)
                return ActivePlaylistContent(
                    playlist: nil,
                    demoStation: demoStation,
                    baseLayerMediaFileId: demoStation.baseLayerMediaFileId,
                    overlayLayerMediaFileId: demoStation.overlayLayerMediaFileId
                )
            }

            // Create synthetic playlist from internal entry
            let playlist = ResolvedPlaylist(
                playlistId: internalEntry.playlistId ?? 0,
                playlistName: internalEntry.playlistName ?? "",
                items: internalEntry.items
            )

            return ActivePlaylistContent(
                playlist: internalEntry.isBlank ? nil : playlist,
                demoStation: demoStation,
                baseLayerMediaFileId: demoStation.baseLayerMediaFileId,
                overlayLayerMediaFileId: demoStation.overlayLayerMediaFileId
            )
        }
    }
}
