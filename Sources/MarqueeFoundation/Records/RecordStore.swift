//
//  RecordStore.swift
//  MarqueeFoundation
//
//  Created by Dustin Nielson
//  Copyright 2026 Dustin Nielson
//
//  Typed store for V2 records[] arrays. Parses the flat records array
//  into typed dictionaries for efficient lookup during resolution.
//
//  Both access-manager and cartridge records feed into the same store.
//  CartridgeConfig uses latest-wins merge; all other types upsert by ID.
//
//  See: CARTRIDGE-GENERATOR-SPEC.md v2.0 §10.1 (Records Pipeline)
//
//  Version: 2.1.0
//

import Foundation
import OSLog
import LoggingKit

/// Logger for RecordStore operations

// MARK: - RecordStore

/// Typed store for V2 cartridge records.
///
/// Usage:
/// ```swift
/// // Parse cartridge response
/// let response = try CartridgeRecordsResponse.from(jsonData: data)
/// var store = RecordStore()
/// store.merge(records: response.records)
///
/// // Parse access-manager response and merge
/// let amResponse = try AccessManagerRecordsResponse.from(jsonData: amData)
/// store.merge(records: amResponse.records)
///
/// // Resolve records to Cartridge
/// let resolver = PlaylistResolver(store: store)
/// let cartridge = try resolver.buildCartridge()
/// ```
public struct RecordStore: Sendable {

    // MARK: - Typed Stores

    /// Bridge record between access-manager and cartridge APIs.
    /// Latest `updated` timestamp wins.
    public var cartridgeConfig: CartridgeConfigRecord?

    /// Screen record (1 per cartridge). Entry point for schedule evaluation.
    public var screen: ScreenRecord?

    /// Playlist records indexed by ID.
    public var playlists: [Int64: PlaylistRecord] = [:]

    /// DemoStation records indexed by ID.
    public var demoStations: [Int64: DemoStationRecord] = [:]

    /// MediaSet records indexed by ID.
    public var mediaSets: [Int64: MediaSetRecord] = [:]

    /// SessionSet records indexed by ID.
    public var sessionSets: [Int64: SessionSetRecord] = [:]

    /// MediaFile records indexed by ID.
    public var mediaFiles: [Int64: MediaFileRecord] = [:]

    /// Session records indexed by ID.
    public var sessions: [Int64: SessionRecord] = [:]

    // MARK: - Initialization

    public init() {}

    /// Initialize from a records array (typically from a single response).
    public init(records: [CartridgeRecord]) {
        merge(records: records)
    }

    // MARK: - Merging

    /// Merge a records array into this store.
    ///
    /// CartridgeConfig uses latest-wins semantics (by `updated` timestamp),
    /// with screen context backfill when the existing config lacks screen info.
    /// All other record types upsert by ID (last write wins for duplicates).
    ///
    /// - Parameter records: Array of typed records from either endpoint
    public mutating func merge(records: [CartridgeRecord]) {
        for record in records {
            switch record {
            case .cartridgeConfig(let config):
                mergeCartridgeConfig(config)

            case .screen(let screen):
                self.screen = screen

            case .playlist(let playlist):
                playlists[playlist.id] = playlist

            case .demoStation(let demoStation):
                demoStations[demoStation.id] = demoStation

            case .mediaSet(let mediaSet):
                mediaSets[mediaSet.id] = mediaSet

            case .sessionSet(let sessionSet):
                sessionSets[sessionSet.id] = sessionSet

            case .mediaFile(let mediaFile):
                mediaFiles[mediaFile.id] = mediaFile

            case .session(let session):
                sessions[session.id] = session

            case .unknown(let type, let id):
                mlog.warning("Unknown record type: \(type), id: \(String(describing: id))")
            }
        }
    }

    /// Merge a CartridgeConfig using latest-wins semantics.
    ///
    /// Logic (matches spec §3.3):
    /// 1. No existing config → use incoming
    /// 2. Incoming is newer → use incoming
    /// 3. Existing is newer but missing screen context → backfill from incoming
    /// 4. Otherwise → keep existing
    private mutating func mergeCartridgeConfig(_ incoming: CartridgeConfigRecord) {
        guard let existing = cartridgeConfig else {
            cartridgeConfig = incoming
            return
        }

        if incoming.updated > existing.updated {
            cartridgeConfig = incoming
        } else if existing.screenId == nil, incoming.screenId != nil {
            // Existing is newer but lacks screen context — backfill.
            // In practice this is rare (cartridge response is usually newer).
            // We can't partially merge structs, so incoming wins if it has
            // screen context that existing lacks.
            cartridgeConfig = incoming
            mlog.info("CartridgeConfig: backfilled screen context from older record")
        }
    }

    // MARK: - Convenience Factories

    /// Create a RecordStore from a cartridge API response.
    ///
    /// - Parameter data: Raw JSON data from `GET /api/cartridge/{projectId}/{screenId}`
    /// - Returns: Populated RecordStore, or nil if parsing fails
    public static func fromCartridgeResponse(_ data: Data) throws -> RecordStore {
        let response = try CartridgeRecordsResponse.from(jsonData: data)
        return RecordStore(records: response.records)
    }

    /// Create a RecordStore from an access-manager API response.
    ///
    /// - Parameter data: Raw JSON data from `GET /api/access-manager/{accessCode}`
    /// - Returns: Populated RecordStore (typically contains only cartridgeConfig + mediaFiles)
    public static func fromAccessManagerResponse(_ data: Data) throws -> RecordStore {
        let response = try AccessManagerRecordsResponse.from(jsonData: data)
        return RecordStore(records: response.records)
    }

    // MARK: - Manifest Conversions

    /// Convert all MediaFile records to manifest format.
    /// Used by PlaylistResolver to build the Cartridge.
    public var mediaFilesManifest: [MediaFileManifestEntry] {
        mediaFiles.values.map { $0.toManifestEntry() }
    }

    /// Convert all Session records to manifest format.
    /// Used by PlaylistResolver to build the Cartridge.
    public var sessionsManifest: [SessionManifestEntry] {
        sessions.values.map { $0.toManifestEntry() }
    }

    // MARK: - Diagnostic

    /// Summary of record counts for logging/debugging.
    public var summary: String {
        """
        RecordStore: \
        config=\(cartridgeConfig != nil ? "1" : "0"), \
        screen=\(screen != nil ? "1" : "0"), \
        playlists=\(playlists.count), \
        demoStations=\(demoStations.count), \
        mediaSets=\(mediaSets.count), \
        sessionSets=\(sessionSets.count), \
        mediaFiles=\(mediaFiles.count), \
        sessions=\(sessions.count)
        """
    }
}
