//
//  MarqueeEntity.swift
//  MarqueeFoundation
//
//  Protocol for all canonical Marquee API entities.
//  Every entity shares: id, partitionId, name, _type, updated, metaData.
//

import Foundation

/// Protocol for all Marquee API entities that share the standard envelope:
/// `id`, `partitionId`, `name`, `_type`, `updated`, `metaData`.
///
/// Entity types conforming to this protocol represent the full CRUD
/// entities as they exist in the API/database — distinct from the
/// flattened cartridge record types (e.g., `ScreenRecord`, `PlaylistRecord`).
public protocol MarqueeEntity: Codable, Sendable, Identifiable where ID == Int64 {
    associatedtype MetaData: Codable & Sendable

    var id: Int64 { get }
    var partitionId: Int64 { get }
    var name: String { get }
    var _type: String { get }
    var updated: Int64 { get }
    var metaData: MetaData { get }
}

// MARK: - Monitor Orientation (shared across non-macOS platforms)

/// Display rotation options for external screens. Raw value is the rotation angle in degrees.
/// Persisted to UserDefaults as a string key.
public enum MonitorOrientationSettings: String, CaseIterable, CustomStringConvertible {
    case landscape = "Landscape"
    case portraitBottomLeft = "Portrait Bottom Left"
    case portraitBottomRight = "Portrait Bottom Right"
    
    public var raw: Float {
        switch self {
        case .landscape:
            return 0
        case .portraitBottomLeft:
            return -90
        case .portraitBottomRight:
            return 90
        }
    }
    
    public var rawString: String {
        switch self {
        case .landscape:
            return "landscape"
        case .portraitBottomLeft:
            return "portraitBottomLeft"
        case .portraitBottomRight:
            return "portraitBottomRight"
        }
    }
    
    public var description: String { rawValue }
}
