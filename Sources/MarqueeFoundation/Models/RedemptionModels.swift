//
//  RedemptionModels.swift
//  MarqueeFoundation
//
//  Created by Dustin Nielson
//  Copyright 2026 Dustin Nielson
//
//  Shared types for API models.
//  Core authentication types (AccessCodeResponse, AccessManagerProjectConfig, DeviceAuthContext)
//  are defined in AccessManagerModels.swift.
//
//  Orientation and TimeDisplay are provided by MarqueeFoundation entity types.
//

import Foundation

// MARK: - Type Aliases for Migration

/// TimeFormat maps to TimeDisplay
public typealias TimeFormat = TimeDisplay

// MARK: - TimeDisplay Convenience

extension TimeDisplay {
    /// Convenience accessor matching legacy TimeFormat naming
    public static var twelveHour: TimeDisplay { .time12hour }
    /// Convenience accessor matching legacy TimeFormat naming
    public static var twentyFourHour: TimeDisplay { .time24hour }
}

// NOTE: OrientationPair.mediaFileId(for:) is defined in Cartridge/OrientationPair.swift
