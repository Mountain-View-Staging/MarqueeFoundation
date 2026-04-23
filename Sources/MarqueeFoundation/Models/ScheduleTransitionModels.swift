//
//  ScheduleTransitionModels.swift
//  MarqueeFoundation
//
//  Models for schedule transition detection and notification.
//  Used by MarqueeCoordinator to inform consumers when the active
//  schedule entry changes — either at the screen level (playlist <-> demoStation)
//  or within a DemoStation's internal schedule.
//

import Foundation

// MARK: - ScheduleTransitionInfo

/// Information about a schedule transition that has occurred.
///
/// Delivered via `MarqueeCoordinatorDelegate.coordinator(_:scheduleDidTransition:)`
/// when the active schedule entry changes during content retrieval.
public struct ScheduleTransitionInfo: Sendable {

    /// What kind of schedule transition occurred.
    public let transitionType: ScheduleTransitionType

    /// Timestamp (Unix milliseconds) when the transition was detected.
    public let effectiveTimestamp: Int64

    /// Previous content context (nil on the first content after initialization).
    public let previous: ScheduleTransitionContext?

    /// New active content context after the transition.
    public let current: ScheduleTransitionContext

    public init(
        transitionType: ScheduleTransitionType,
        effectiveTimestamp: Int64,
        previous: ScheduleTransitionContext?,
        current: ScheduleTransitionContext
    ) {
        self.transitionType = transitionType
        self.effectiveTimestamp = effectiveTimestamp
        self.previous = previous
        self.current = current
    }
}

// MARK: - ScheduleTransitionType

/// The kind of schedule transition that occurred.
public enum ScheduleTransitionType: String, Sendable {

    /// Screen-level schedule entry change.
    /// One playlist or demoStation replaced by another in the screen's schedule.
    case screenSchedule

    /// DemoStation internal schedule change.
    /// The active internal playlist changed within the same DemoStation.
    case demoStationInternal
}

// MARK: - ScheduleTransitionContext

/// Context snapshot describing one side of a schedule transition.
///
/// For screen-level transitions, both `previous` and `current` contexts are provided.
/// For DemoStation internal transitions, the context describes the new internal entry
/// within the same DemoStation.
public struct ScheduleTransitionContext: Sendable {

    /// Whether this entry is a direct playlist or a demoStation.
    public let resourceType: ScheduleResourceType

    /// Playlist ID (if this entry is or contains a playlist).
    public let playlistId: Int64?

    /// Playlist name (if available).
    public let playlistName: String?

    /// DemoStation ID (if this entry is a demoStation).
    public let demoStationId: Int64?

    /// DemoStation name (if available).
    public let demoStationName: String?

    public init(
        resourceType: ScheduleResourceType,
        playlistId: Int64?,
        playlistName: String?,
        demoStationId: Int64?,
        demoStationName: String?
    ) {
        self.resourceType = resourceType
        self.playlistId = playlistId
        self.playlistName = playlistName
        self.demoStationId = demoStationId
        self.demoStationName = demoStationName
    }
}
