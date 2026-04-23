//
//  PlaylistResolver.swift
//  MarqueeFoundation
//
//  Created by Dustin Nielson
//  Copyright 2026 Dustin Nielson
//
//  Client-side resolution of records into Cartridge types.
//  Walks the record graph: Screen → Playlist/DemoStation → MediaSet/SessionSet → MediaFile
//
//  The Lambda emits flat records, and the consumer device performs the graph
//  traversal to build the resolved Cartridge structure.
//
//  See: CARTRIDGE-GENERATOR-SPEC.md v2.0 §10 (Consumer Processing Guide)
//       CARTRIDGE-GENERATOR-SPEC.md v2.0 §10.3 (Playlist Item Processing)
//
//  Version: 3.0.0
//

import Foundation
import OSLog
import LoggingKit

/// Logger for PlaylistResolver operations

// MARK: - PlaylistResolver

/// Resolves records into Cartridge and playlist structures.
///
/// The resolver reads from a `RecordStore` and produces `Cartridge`,
/// `ResolvedPlaylist`, `ContentItem`, and `ScheduleEntry` types that
/// `PlaylistManager` and downstream code expects.
///
/// Usage:
/// ```swift
/// let store = try RecordStore.fromCartridgeResponse(data)
/// let resolver = PlaylistResolver(store: store)
/// let cartridge = try resolver.buildCartridge()
/// ```
public struct PlaylistResolver {

    /// The record store containing all parsed records.
    public let store: RecordStore

    // MARK: - Initialization

    public init(store: RecordStore) {
        self.store = store
    }

    // MARK: - Build Cartridge (Top-Level)

    /// Build a complete Cartridge from the records.
    ///
    /// This is the primary entry point. The resulting Cartridge can be
    /// passed directly to `PlaylistManager` and all downstream code.
    ///
    /// - Throws: `RecordStoreError` if required records are missing
    /// - Returns: A fully resolved Cartridge
    public func buildCartridge() throws -> Cartridge {
        guard let config = store.cartridgeConfig else {
            throw RecordStoreError.missingCartridgeConfig
        }
        guard let screen = store.screen else {
            throw RecordStoreError.missingScreen
        }

        // Resolve schedule entries from screen's scheduledResources
        let schedule = resolveSchedule()

        // Build manifests from all records in the store
        let mediaFilesManifest = store.mediaFilesManifest
        let sessionsManifest = store.sessionsManifest

        // Convert days from record format to CartridgeModels format
        let days: [ProjectDay] = config.days.map { day in
            ProjectDay(
                name: day.name,
                currentDay: day.currentDay,
                label: nil,
                timestamps: ProjectDayTimestamps(
                    startOfDay: day.timestamps.startOfDay,
                    endOfDay: day.timestamps.endOfDay
                )
            )
        }

        // Determine orientation
        let orientationString = config.orientation ?? screen.orientation
        let orientation = Orientation(rawValue: orientationString) ?? .landscape

        // Assemble the CartridgeMetaData
        let metaData = CartridgeMetaData(
            mediaLibraryPath: config.mediaLibraryPath,
            screenId: config.screenId ?? screen.id,
            screenCode: config.screenCode ?? screen.screenCode,
            orientation: orientation,
            timezone: config.timezone,
            timeFormat: TimeFormat(rawValue: config.timeFormat) ?? .twelveHour,
            days: days,
            generatedAt: config.generatedAt,
            aesthetic: config.aesthetic,
            defaultLogo: config.defaultLogo,
            mediaFiles: mediaFilesManifest,
            sessions: sessionsManifest,
            schedule: schedule
        )

        return Cartridge(
            id: config.generatedAt ?? config.updated,
            partitionId: config.projectId,
            name: "Cartridge - \(screen.name)",
            _type: "cartridge",
            updated: config.updated,
            metaData: metaData
        )
    }

    // MARK: - Schedule Resolution (Level 1)

    /// Resolve the screen's scheduledResources into ScheduleEntry array.
    ///
    /// Walks each scheduled resource, resolving playlists and demo stations
    /// into the nested structure that PlaylistManager expects.
    ///
    /// See: CARTRIDGE-GENERATOR-SPEC.md v2.0 §10.2
    public func resolveSchedule() -> [ScheduleEntry] {
        guard let screen = store.screen else {
            mlog.warning("No screen record — returning empty schedule")
            return []
        }

        var entries: [ScheduleEntry] = []

        for sr in screen.scheduledResources {
            switch sr.resourceType {
            case .playlist:
                if let resolved = resolvePlaylist(sr.resourceId) {
                    entries.append(ScheduleEntry(
                        timestamp: sr.timestamp,
                        resourceType: .playlist,
                        playlist: resolved,
                        demoStation: nil
                    ))
                } else {
                    mlog.warning("Failed to resolve playlist \(sr.resourceId) in schedule")
                }

            case .demoStation:
                #if os(macOS)
                if let resolved = resolveDemoStation(sr.resourceId) {
                    entries.append(ScheduleEntry(
                        timestamp: sr.timestamp,
                        resourceType: .demoStation,
                        playlist: nil,
                        demoStation: resolved
                    ))
                } else {
                    mlog.warning("Failed to resolve demoStation \(sr.resourceId) in schedule")
                }
                #else
                mlog.info("Skipping demoStation \(sr.resourceId) — not supported on this platform")
                #endif
            }
        }

        // Sort by timestamp ascending (spec requires this)
        return entries.sorted { ($0.timestamp ?? 0) < ($1.timestamp ?? 0) }
    }

    // MARK: - Playlist Resolution (Level 3)

    /// Resolve a single Playlist into ResolvedPlaylist.
    ///
    /// Walks the playlist's library entries, resolving each MediaSet
    /// or SessionSet into ContentItem arrays.
    ///
    /// See: CARTRIDGE-GENERATOR-SPEC.md v2.0 §10.3
    public func resolvePlaylist(_ playlistId: Int64) -> ResolvedPlaylist? {
        guard let playlist = store.playlists[playlistId] else {
            mlog.warning("Playlist not found: \(playlistId)")
            return nil
        }

        var items: [ContentItem] = []

        for entry in playlist.library {
            switch entry.resourceType {
            case .mediaSet:
                let mediaSetItems = resolveMediaSetItems(
                    mediaSetId: entry.resourceId,
                    directives: entry.directives,
                    itemDirectives: entry.itemDirectives,
                    playlistId: playlist.id,
                    playlistName: playlist.name
                )
                items.append(contentsOf: mediaSetItems)

            case .sessionSet:
                if let sessionItem = resolveSessionSetItem(
                    sessionSetId: entry.resourceId,
                    directives: entry.directives,
                    playlistId: playlist.id,
                    playlistName: playlist.name
                ) {
                    items.append(sessionItem)
                }

            case .other:
                break
            }
        }

        return ResolvedPlaylist(
            playlistId: playlist.id,
            playlistName: playlist.name,
            // V2.3 player hints (pass-through from admin metaData)
            shuffle: playlist.shuffle ?? false,
            isSeamlessVideo: playlist.isSeamlessVideo ?? false,
            items: items
        )
    }

    // MARK: - MediaSet Resolution

    /// Resolve a MediaSet's library into ContentItem array.
    ///
    /// For each MediaFile ID in the MediaSet's library:
    /// 1. Look up the MediaFile record
    /// 2. Determine directives (merge parent into child; child wins at matching timestamps)
    /// 3. Build a ContentItem
    ///
    /// See: CARTRIDGE-GENERATOR-SPEC.md v2.0 §10.3 (evaluatePlaylist)
    public func resolveMediaSetItems(
        mediaSetId: Int64,
        directives: [RecordDirective],
        itemDirectives: [ItemDirectiveEntry],
        playlistId: Int64,
        playlistName: String
    ) -> [ContentItem] {
        guard let mediaSet = store.mediaSets[mediaSetId] else {
            mlog.warning("MediaSet not found: \(mediaSetId)")
            return []
        }

        // ─── Chunked Video: merge all library items into a single ContentItem ───
        // When chunkedVideo is true, the library items are sequential chunks of
        // one video. The consumer merges them via VideoMerge.compose(urls:).
        if mediaSet.chunkedVideo == true {
            let chunkIds = mediaSet.library

            guard !chunkIds.isEmpty else {
                mlog.warning("Chunked video MediaSet \(mediaSetId) has empty library")
                return []
            }

            let primaryId = chunkIds[0]
            guard store.mediaFiles[primaryId] != nil else {
                mlog.warning("Primary chunk MediaFile not found: \(primaryId) in chunked MediaSet \(mediaSetId)")
                return []
            }

            // Sum durations of all chunks for total playback time
            let totalDuration: Double = chunkIds.compactMap { id in
                store.mediaFiles[id]?.duration
            }.reduce(0, +)

            // Use group-level directives (item-level overrides don't apply to chunks)
            let resolvedDirectives = directives.map { $0.toDirective() }

            let item = ContentItem(
                subType: .mediaItem,
                mediaFileId: primaryId,
                duration: totalDuration > 0 ? totalDuration : nil,
                hasTransparency: false,
                backingMediaFileId: nil,
                chunkedMediaFileIds: chunkIds,
                directives: resolvedDirectives,
                origin: ContentOrigin(
                    playlistId: playlistId,
                    playlistName: playlistName,
                    mediaSetId: mediaSetId,
                    mediaItemId: primaryId,
                    mediaFileId: primaryId
                )
            )

            return [item]
        }

        // ─── Standard MediaSet: one ContentItem per file ────────────────────────
        var items: [ContentItem] = []

        for mediaFileId in mediaSet.library {
            guard let mediaFile = store.mediaFiles[mediaFileId] else {
                mlog.warning("MediaFile not found: \(mediaFileId) in MediaSet \(mediaSetId)")
                continue
            }

            // Directive resolution: merge parent into child, child wins at matching timestamps
            let resolvedDirectives: [Directive]
            if let itemOverride = itemDirectives.first(where: { $0.mediaFileId == mediaFileId }) {
                let childDirectives = itemOverride.directives.map { $0.toDirective() }
                let childTimestamps = Set(childDirectives.map { $0.timestamp })
                let inheritedParent = directives
                    .map { $0.toDirective() }
                    .filter { !childTimestamps.contains($0.timestamp) }
                resolvedDirectives = (childDirectives + inheritedParent)
                    .sorted { $0.timestamp < $1.timestamp }
            } else {
                resolvedDirectives = directives.map { $0.toDirective() }
            }

            // Build ContentItem
            let item = ContentItem(
                subType: .mediaItem,
                mediaFileId: mediaFile.id,
                duration: mediaFile.duration,
                hasTransparency: mediaFile.hasTransparency,
                backingMediaFileId: mediaFile.hasTransparency ? mediaSet.backingMediaFileId : nil,
                directives: resolvedDirectives,
                // SessionSet-specific fields (nil for media items)
                sessionSetId: nil,
                sessionSetName: nil,
                renderModes: nil,
                sessionTimes: nil,
                brandingMediaFileId: nil,
                // Origin tracking
                origin: ContentOrigin(
                    playlistId: playlistId,
                    playlistName: playlistName,
                    mediaSetId: mediaSetId,
                    mediaItemId: mediaFile.id,
                    mediaFileId: mediaFile.id
                )
            )

            items.append(item)
        }

        return items
    }

    // MARK: - SessionSet Resolution

    /// Resolve a SessionSet into a single ContentItem.
    ///
    /// SessionSets map to one ContentItem with embedded session time slots.
    /// The consumer evaluates current session at runtime by comparing
    /// startTime/endTime to the current timestamp.
    ///
    /// See: CARTRIDGE-GENERATOR-SPEC.md v2.0 §10.3
    public func resolveSessionSetItem(
        sessionSetId: Int64,
        directives: [RecordDirective],
        playlistId: Int64,
        playlistName: String
    ) -> ContentItem? {
        guard let sessionSet = store.sessionSets[sessionSetId] else {
            mlog.warning("SessionSet not found: \(sessionSetId)")
            return nil
        }

        // Build time slots from the SessionSet's library
        let timeSlots: [SessionTimeSlot] = sessionSet.library.compactMap { ref in
            SessionTimeSlot(
                sessionId: ref.sessionId,
                sessionTimeId: ref.sessionTimeId,
                startTime: ref.startTime,
                endTime: ref.endTime
            )
        }

        guard !timeSlots.isEmpty else {
            mlog.warning("SessionSet \(sessionSetId) has no valid time slots")
            return nil
        }

        let resolvedDirectives = directives.map { $0.toDirective() }

        return ContentItem(
            subType: .sessionSet,
            mediaFileId: nil,
            duration: sessionSet.duration,
            hasTransparency: true, // SessionSets are inherently transparent
            backingMediaFileId: sessionSet.backingMediaFileId,
            directives: resolvedDirectives,
            sessionSetId: sessionSet.id,
            sessionSetName: sessionSet.name,
            renderModes: sessionSet.renderModes,
            sessionTimes: timeSlots,
            brandingMediaFileId: sessionSet.backingMediaFileId,
            logoMediaFileId: sessionSet.logoMediaFileId,
            origin: ContentOrigin(
                playlistId: playlistId,
                playlistName: playlistName,
                sessionSetId: sessionSet.id
            )
        )
    }

    // MARK: - DemoStation Resolution (Level 2)

    /// Resolve a DemoStation into ResolvedDemoStation.
    ///
    /// Walks the DemoStation's internal schedule, resolving each playlist
    /// reference into a DemoStationScheduleEntry with resolved items.
    ///
    /// See: CARTRIDGE-GENERATOR-SPEC.md v2.0 §10.2 (evaluateDemoStation)
    public func resolveDemoStation(_ demoStationId: Int64) -> ResolvedDemoStation? {
        guard let demoStation = store.demoStations[demoStationId] else {
            mlog.warning("DemoStation not found: \(demoStationId)")
            return nil
        }

        // Resolve internal schedule entries
        var internalSchedule: [DemoStationScheduleEntry] = []

        for entry in demoStation.library {
            if entry.resourceId == 0 {
                // Blank slot — branding only, no content
                internalSchedule.append(DemoStationScheduleEntry(
                    startTime: entry.startTime,
                    playlistId: nil,
                    playlistName: nil,
                    items: []
                ))
            } else if let resolved = resolvePlaylist(entry.resourceId) {
                internalSchedule.append(DemoStationScheduleEntry(
                    startTime: entry.startTime,
                    playlistId: resolved.playlistId,
                    playlistName: resolved.playlistName,
                    items: resolved.items
                ))
            } else {
                // Failed to resolve — treat as blank
                mlog.warning("Failed to resolve playlist \(entry.resourceId) in DemoStation \(demoStationId)")
                internalSchedule.append(DemoStationScheduleEntry(
                    startTime: entry.startTime,
                    playlistId: nil,
                    playlistName: nil,
                    items: []
                ))
            }
        }

        // Sort internal schedule by startTime ascending
        internalSchedule.sort { ($0.startTime ?? 0) < ($1.startTime ?? 0) }

        return ResolvedDemoStation(
            demoStationId: demoStation.id,
            demoStationName: demoStation.name,
            baseLayerMediaFileId: demoStation.backingMediaFileId,
            overlayLayerMediaFileId: demoStation.overlayMediaFileId,
            // V2.3: PIP orientation (opposite of screen) for playlist content
            pipOrientation: demoStation.pipOrientation,
            internalSchedule: internalSchedule
        )
    }
}
