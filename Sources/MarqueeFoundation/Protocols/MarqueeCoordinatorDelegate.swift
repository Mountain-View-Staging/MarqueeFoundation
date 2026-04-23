//
//  AnyObjectDelegate.swift
//  MarqueeFoundation
//
//  Created by Dustin Nielson
//  Copyright 2026 Dustin Nielson
//
//  Delegate protocol for receiving coordinator lifecycle events.
//  All callbacks are delivered on the main thread.
//
//  Version: 4.0.0
//

import Foundation

// MARK: - AnyObjectDelegate

/// Delegate protocol for receiving coordinator lifecycle events.
///
/// All callbacks are delivered on the main thread.
///
/// ## Required Methods
/// None - all methods have default implementations.
///
/// ## Recommended Methods
/// At minimum, implement:
/// - `coordinator(_:didInitializeWithCartridge:)` - Start displaying content
/// - `coordinator(_:didEncounterError:)` - Handle errors
/// - `coordinator(_:mediaFileDidBecomeAvailable:)` - Track media downloads
@MainActor
public protocol AnyObjectDelegate: AnyObject {

    // MARK: - Initialization Events

    /// Called when initialization starts.
    ///
    /// Show loading UI here.
    func coordinatorDidStartInitialization(_ coordinator: AnyObject)

    /// Called when access code is successfully redeemed.
    ///
    /// At this point:
    /// - `coordinator.projectConfig` is available
    /// - For screenless clients, this may be the final step
    /// - For screen-based clients, screen code redemption is next
    ///
    /// - Parameters:
    ///   - coordinator: The coordinator
    ///   - context: Authentication context with project config
    func coordinator(_ coordinator: AnyObject, didRedeemAccessCode context: DeviceAuthContext)

    /// Called when screen code is successfully redeemed.
    ///
    /// - Parameters:
    ///   - coordinator: The coordinator
    ///   - screenId: The resolved screen ID
    func coordinator(_ coordinator: AnyObject, didRedeemScreenCode screenId: Int64)

    /// Called when initialization completes with a cartridge.
    ///
    /// At this point:
    /// - `coordinator.cartridge` is available
    /// - `coordinator.mediaStorageDirectory` is configured
    /// - Media file sync has started
    /// - Content can be displayed (subject to media availability)
    ///
    /// ## Usage
    /// ```swift
    /// func coordinator(_ coordinator: AnyObject, didInitializeWithCartridge cartridge: Cartridge) {
    ///     // Start content display loop
    ///     displayNextContent()
    /// }
    ///
    /// func displayNextContent() {
    ///     let timestamp = Int64(Date().timeIntervalSince1970 * 1000)
    ///     if let item = coordinator.getCurrentItem(at: timestamp) {
    ///         display(item)
    ///         // Schedule next content after suggestedDuration
    ///         DispatchQueue.main.asyncAfter(deadline: .now() + item.suggestedDuration) {
    ///             displayNextContent()
    ///         }
    ///     }
    /// }
    /// ```
    ///
    /// - Parameters:
    ///   - coordinator: The coordinator
    ///   - cartridge: The loaded cartridge
    func coordinator(_ coordinator: AnyObject, didInitializeWithCartridge cartridge: Cartridge)

    /// Called when screenless initialization completes.
    ///
    /// For clients that don't use screen codes, this indicates
    /// the project config is ready for use.
    func coordinatorDidCompleteScreenlessInitialization(_ coordinator: AnyObject)

    // MARK: - Cache Resume Events

    /// Called when resuming from cache succeeds.
    ///
    /// Content can be displayed immediately using the cached cartridge.
    /// A background refresh may update content later.
    ///
    /// - Parameters:
    ///   - coordinator: The coordinator
    ///   - cartridge: The cached cartridge
    func coordinatorDidResumeFromCache(_ coordinator: AnyObject, cartridge: Cartridge)

    /// Called when cache resume is not possible.
    ///
    /// Fall back to normal initialization.
    ///
    /// - Parameters:
    ///   - coordinator: The coordinator
    ///   - reason: Why cache resume failed
    func coordinator(_ coordinator: AnyObject, cacheResumeUnavailable reason: CacheResumeFailureReason)

    // MARK: - Update Events

    /// Called when cartridge is updated.
    ///
    /// This can occur from:
    /// - Auto-refresh polling
    /// - Manual refresh
    /// - Background refresh after cache resume
    ///
    /// The coordinator automatically syncs new media files.
    /// Consider refreshing displayed content when this occurs.
    ///
    /// - Parameters:
    ///   - coordinator: The coordinator
    ///   - cartridge: The updated cartridge
    func coordinator(_ coordinator: AnyObject, cartridgeDidUpdate cartridge: Cartridge)

    /// Called when token is refreshed.
    ///
    /// No action typically needed - the coordinator handles token refresh automatically.
    func coordinatorDidRefreshToken(_ coordinator: AnyObject)

    // MARK: - Config Update Events

    /// Called when the project configuration changes.
    ///
    /// Fires when a config poll or token refresh detects changes to
    /// `ProjectConfig`, which includes:
    /// - Default backgrounds (wallpaper) — portrait and landscape variants
    /// - Default backing layers
    /// - Default overlay layers
    /// - Timezone
    /// - Time format
    ///
    /// Common use: reload desktop wallpaper when `defaultBackground` changes.
    ///
    /// - Parameters:
    ///   - coordinator: The coordinator
    ///   - config: The updated ProjectConfig
    ///   - previousConfig: The previous ProjectConfig (for field-level comparison)
    func coordinator(_ coordinator: AnyObject, projectConfigDidUpdate config: ProjectConfig, previousConfig: ProjectConfig)

    // MARK: - Screen Change Events

    /// Called before switching to a new screen.
    ///
    /// Current content will be cleared.
    ///
    /// - Parameters:
    ///   - coordinator: The coordinator
    ///   - screenCode: The new screen code
    func coordinator(_ coordinator: AnyObject, willSwitchToScreen screenCode: String)

    /// Called after switching to a new screen.
    ///
    /// New content is available. Media sync has started.
    ///
    /// - Parameters:
    ///   - coordinator: The coordinator
    ///   - screenCode: The new screen code
    ///   - cartridge: The new cartridge
    func coordinator(_ coordinator: AnyObject, didSwitchToScreen screenCode: String, cartridge: Cartridge)

    // MARK: - Schedule Transition Events

    /// Called when the active schedule entry changes.
    ///
    /// This fires when:
    /// - The screen-level schedule transitions between playlists or demoStations
    /// - A DemoStation's internal schedule transitions between playlists
    ///
    /// Detected automatically by the internal schedule monitor (every 10 seconds)
    /// and during `getCurrentItem(at:)` calls. The first evaluation after
    /// initialization establishes the baseline and does not fire a transition.
    ///
    /// Use this to:
    /// - Switch between playlist and demoStation display modes
    /// - Start/stop DemoStation branding compositing
    /// - Reset content state for a new playlist
    /// - Log schedule transitions for diagnostics
    ///
    /// - Parameters:
    ///   - coordinator: The coordinator
    ///   - transition: Details about what changed
    func coordinator(_ coordinator: AnyObject, scheduleDidTransition transition: ScheduleTransitionInfo)

    // MARK: - Media Events

    /// Called when a media file download completes.
    ///
    /// Use this to:
    /// - Update download progress UI
    /// - Begin displaying content that was waiting for this file
    ///
    /// - Parameters:
    ///   - coordinator: The coordinator
    ///   - filename: The downloaded filename
    func coordinator(_ coordinator: AnyObject, mediaFileDidBecomeAvailable filename: String)

    /// Called when all media files are downloaded.
    ///
    /// All content is now available for display.
    func coordinatorDidCompleteMediaSync(_ coordinator: AnyObject)

    /// Called when media sync starts.
    ///
    /// - Parameters:
    ///   - coordinator: The coordinator
    ///   - totalFiles: Total number of files to sync
    func coordinator(_ coordinator: AnyObject, mediaFileSyncDidStart totalFiles: Int)

    /// Called when a media file download fails.
    ///
    /// Failed files are automatically retried. Content using this file
    /// will be skipped until it becomes available.
    ///
    /// - Parameters:
    ///   - coordinator: The coordinator
    ///   - filename: The failed filename
    ///   - error: The error that occurred
    func coordinator(_ coordinator: AnyObject, mediaFileDidFail filename: String, error: Error)

    // MARK: - Branding Events

    /// Called when a branding asset becomes available.
    ///
    /// Branding assets include:
    /// - DemoStation base layers (backgrounds)
    /// - DemoStation overlay layers (foregrounds)
    /// - SessionSet branding images
    /// - Default backgrounds from project config
    ///
    /// - Parameters:
    ///   - coordinator: The coordinator
    ///   - availability: Details about the available branding asset
    func coordinator(_ coordinator: AnyObject, brandingAssetAvailable availability: BrandingAssetAvailability)

    // MARK: - Factory Reset Events

    /// Called when a factory reset is performed via the admin code combination
    /// (access code `MVSADMIN` + screen code `RESET`).
    ///
    /// The coordinator has already cleared all persisted data:
    /// - Cartridge cache (disk)
    /// - Downloaded media files and metadata (disk)
    /// - Playlist state, schedule tracking, auth context (memory)
    ///
    /// The consumer app should:
    /// - Clear in-memory cartridge and coordinator references
    /// - Clear all zone content (textures, video players)
    /// - Restore bundled fallback/branded content
    /// - Clear saved device configuration from UserDefaults
    /// - Reset access/screen code input fields
    func coordinatorDidPerformFactoryReset(_ coordinator: AnyObject)

    // MARK: - Error Events

    /// Called when an error occurs.
    ///
    /// Errors can occur during:
    /// - Auto-refresh (cartridge or token)
    /// - Background operations
    /// - Media downloads
    ///
    /// The coordinator attempts to recover automatically when possible.
    /// Initialization errors are thrown, not delivered here.
    ///
    /// - Parameters:
    ///   - coordinator: The coordinator
    ///   - error: The error that occurred
    func coordinator(_ coordinator: AnyObject, didEncounterError error: Error)

    // MARK: - Network Events

    /// Called when network status changes.
    ///
    /// Use this to:
    /// - Show/hide network status indicators
    /// - Log connectivity for diagnostics
    ///
    /// - Parameters:
    ///   - coordinator: The coordinator
    ///   - isAvailable: true if network is now available
    ///   - error: The network error (when isAvailable is false)
    func coordinator(_ coordinator: AnyObject, networkStatusChanged isAvailable: Bool, error: Error?)

    // MARK: - Phase Events

    /// Called when the coordinator phase changes.
    ///
    /// Use this for detailed progress tracking.
    ///
    /// - Parameters:
    ///   - coordinator: The coordinator
    ///   - phase: The new phase
    func coordinator(_ coordinator: AnyObject, phaseDidChange phase: CoordinatorPhase)
}

// MARK: - Default Implementations

public extension AnyObjectDelegate {

    func coordinatorDidStartInitialization(_ coordinator: AnyObject) {}

    func coordinator(_ coordinator: AnyObject, didRedeemAccessCode context: DeviceAuthContext) {}

    func coordinator(_ coordinator: AnyObject, didRedeemScreenCode screenId: Int64) {}

    func coordinator(_ coordinator: AnyObject, didInitializeWithCartridge cartridge: Cartridge) {}

    func coordinatorDidCompleteScreenlessInitialization(_ coordinator: AnyObject) {}

    func coordinatorDidResumeFromCache(_ coordinator: AnyObject, cartridge: Cartridge) {}

    func coordinator(_ coordinator: AnyObject, cacheResumeUnavailable reason: CacheResumeFailureReason) {}

    func coordinator(_ coordinator: AnyObject, cartridgeDidUpdate cartridge: Cartridge) {}

    func coordinatorDidRefreshToken(_ coordinator: AnyObject) {}

    func coordinator(_ coordinator: AnyObject, projectConfigDidUpdate config: ProjectConfig, previousConfig: ProjectConfig) {}

    func coordinator(_ coordinator: AnyObject, willSwitchToScreen screenCode: String) {}

    func coordinator(_ coordinator: AnyObject, didSwitchToScreen screenCode: String, cartridge: Cartridge) {}

    func coordinator(_ coordinator: AnyObject, scheduleDidTransition transition: ScheduleTransitionInfo) {}

    func coordinator(_ coordinator: AnyObject, mediaFileDidBecomeAvailable filename: String) {}

    func coordinatorDidCompleteMediaSync(_ coordinator: AnyObject) {}

    func coordinator(_ coordinator: AnyObject, mediaFileSyncDidStart totalFiles: Int) {}

    func coordinator(_ coordinator: AnyObject, mediaFileDidFail filename: String, error: Error) {}

    func coordinator(_ coordinator: AnyObject, brandingAssetAvailable availability: BrandingAssetAvailability) {}

    func coordinatorDidPerformFactoryReset(_ coordinator: AnyObject) {}

    func coordinator(_ coordinator: AnyObject, didEncounterError error: Error) {}

    func coordinator(_ coordinator: AnyObject, networkStatusChanged isAvailable: Bool, error: Error?) {}

    func coordinator(_ coordinator: AnyObject, phaseDidChange phase: CoordinatorPhase) {}
}
