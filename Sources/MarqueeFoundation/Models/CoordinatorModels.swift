//
//  CoordinatorModels.swift
//  MarqueeFoundation
//
//  Coordinator phase and cache resume enums.
//

import Foundation

// MARK: - CoordinatorPhase

public enum CoordinatorPhase: Sendable, Equatable {
    /// Not started
    case idle
    /// Redeeming access code (Step 1)
    case redeemingAccessCode
    /// Redeeming screen code (Step 2)
    case redeemingScreenCode
    /// Fetching cartridge (Step 3)
    case fetchingCartridge
    /// Syncing media files (Step 4)
    case syncingMedia
    /// Fully initialized and ready
    case ready
    /// Failed with error
    case error(String)

    public static func == (lhs: CoordinatorPhase, rhs: CoordinatorPhase) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle),
             (.redeemingAccessCode, .redeemingAccessCode),
             (.redeemingScreenCode, .redeemingScreenCode),
             (.fetchingCartridge, .fetchingCartridge),
             (.syncingMedia, .syncingMedia),
             (.ready, .ready):
            return true
        case (.error(let a), .error(let b)):
            return a == b
        default:
            return false
        }
    }
}

// MARK: - CacheResumeFailureReason

public enum CacheResumeFailureReason: Sendable {
    /// No cached cartridge available
    case noCachedCartridge
    /// Saved configuration is incomplete
    case incompleteConfiguration
    /// Cached cartridge doesn't match configuration
    case cartridgeMismatch
}
