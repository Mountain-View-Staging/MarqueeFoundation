//
//  MediaFileManagerDelegate.swift
//  MarqueeFoundation
//
//  Created by Dustin Nielson
//  Copyright 2026 Dustin Nielson
//
//  Delegate protocol for MediaFileManager callbacks.
//
//  Version: 2.0.0
//

import Foundation

// MARK: - BrandingAssetType

/// Types of branding assets that can be notified as available
public enum BrandingAssetType: String, Sendable {
    /// DemoStation base layer (background branding)
    case baseLayer = "baseLayer"

    /// DemoStation overlay layer (foreground logos/frames)
    case overlayLayer = "overlayLayer"

    /// Default portrait background from project config
    case defaultBackgroundPortrait = "defaultBackgroundPortrait"

    /// Default landscape background from project config
    case defaultBackgroundLandscape = "defaultBackgroundLandscape"

    /// Default portrait backing layer from project config
    case defaultBackingPortrait = "defaultBackingPortrait"

    /// Default landscape backing layer from project config
    case defaultBackingLandscape = "defaultBackingLandscape"

    /// Default portrait overlay layer from project config
    case defaultOverlayPortrait = "defaultOverlayPortrait"

    /// Default landscape overlay layer from project config
    case defaultOverlayLandscape = "defaultOverlayLandscape"

    /// SessionSet branding background
    case sessionSetBranding = "sessionSetBranding"
}

// MARK: - BrandingAssetAvailability

/// Information about an available branding asset
public struct BrandingAssetAvailability: Sendable {
    /// Type of branding asset
    public let assetType: BrandingAssetType

    /// Media file ID from cartridge
    public let mediaFileId: Int64

    /// Local URL to the cached file
    public let localURL: URL

    /// Filename of the asset
    public let filename: String

    /// Whether this was newly downloaded (true) or already existed (false)
    public let wasDownloaded: Bool

    public init(
        assetType: BrandingAssetType,
        mediaFileId: Int64,
        localURL: URL,
        filename: String,
        wasDownloaded: Bool
    ) {
        self.assetType = assetType
        self.mediaFileId = mediaFileId
        self.localURL = localURL
        self.filename = filename
        self.wasDownloaded = wasDownloaded
    }
}

// MARK: - MediaFileManagerDelegate

/// Delegate protocol for MediaFileManager to communicate with its owner.
/// All callbacks are delivered on the main thread.
public protocol MediaFileManagerDelegate: AnyObject {

    // MARK: - Initialization

    /// Called immediately after MediaFileManager initializes
    /// - Parameters:
    ///   - manager: The MediaFileManager instance
    ///   - path: The URL to the media storage directory
    func mediaFileManager(
        _ manager: AnyObject,
        didInitializeWithStoragePath path: URL
    )

    // MARK: - Sync Lifecycle

    /// Called when a sync operation begins
    /// - Parameters:
    ///   - manager: The MediaFileManager instance
    ///   - fileCount: Total number of files to process
    func mediaFileManager(
        _ manager: AnyObject,
        didStartSync fileCount: Int
    )

    /// Called when a sync operation completes
    /// - Parameters:
    ///   - manager: The MediaFileManager instance
    ///   - result: Summary of the sync operation
    func mediaFileManager(
        _ manager: AnyObject,
        didCompleteSync result: MediaFileSyncResult
    )

    // MARK: - Download Progress

    /// Called to report download progress for a specific file
    /// - Parameters:
    ///   - manager: The MediaFileManager instance
    ///   - progress: Download progress (0.0 to 1.0)
    ///   - filename: Name of file being downloaded
    func mediaFileManager(
        _ manager: AnyObject,
        downloadProgress progress: Double,
        forFile filename: String
    )

    /// Called when a single file download completes successfully
    /// - Parameters:
    ///   - manager: The MediaFileManager instance
    ///   - filename: Name of the downloaded file
    func mediaFileManager(
        _ manager: AnyObject,
        didDownloadFile filename: String
    )

    // MARK: - Branding Asset Availability

    /// Called when a branding asset becomes available (downloaded or already cached).
    ///
    /// This notification is triggered when:
    /// - A branding file finishes downloading
    /// - `notifyBrandingAvailability(for:)` is called and files exist locally
    /// - Mode transitions occur (DemoStation ↔ Playlist) and branding files are ready
    ///
    /// Use this to update display layers when branding assets are ready to render.
    ///
    /// - Parameters:
    ///   - manager: The MediaFileManager instance
    ///   - asset: Information about the available branding asset
    func mediaFileManager(
        _ manager: AnyObject,
        brandingAssetAvailable asset: BrandingAssetAvailability
    )

    // MARK: - Error Handling

    /// Called when an error occurs during operations
    /// - Parameters:
    ///   - manager: The MediaFileManager instance
    ///   - error: The error that occurred
    func mediaFileManager(
        _ manager: AnyObject,
        didEncounterError error: MediaFileManagerError
    )

    // MARK: - Completion Events

    /// Called when all downloads complete and retry queue is empty
    /// - Parameter manager: The MediaFileManager instance
    func mediaFileManagerDidCompleteAllDownloads(_ manager: AnyObject)

    /// Called after orphaned file cleanup completes
    /// - Parameters:
    ///   - manager: The MediaFileManager instance
    ///   - count: Number of orphaned files removed
    func mediaFileManager(
        _ manager: AnyObject,
        didCleanupOrphanedFiles count: Int
    )
}

// MARK: - Default Implementations

public extension MediaFileManagerDelegate {

    func mediaFileManager(
        _ manager: AnyObject,
        didStartSync fileCount: Int
    ) {
        // Optional - default empty implementation
    }

    func mediaFileManager(
        _ manager: AnyObject,
        downloadProgress progress: Double,
        forFile filename: String
    ) {
        // Optional - default empty implementation
    }

    func mediaFileManager(
        _ manager: AnyObject,
        didDownloadFile filename: String
    ) {
        // Optional - default empty implementation
    }

    func mediaFileManager(
        _ manager: AnyObject,
        brandingAssetAvailable asset: BrandingAssetAvailability
    ) {
        // Optional - default empty implementation
    }

    func mediaFileManagerDidCompleteAllDownloads(_ manager: AnyObject) {
        // Optional - default empty implementation
    }

    func mediaFileManager(
        _ manager: AnyObject,
        didCleanupOrphanedFiles count: Int
    ) {
        // Optional - default empty implementation
    }
}
