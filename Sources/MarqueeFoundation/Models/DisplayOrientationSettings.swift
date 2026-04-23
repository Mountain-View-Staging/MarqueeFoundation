//
//  DisplayOrientationSettings.swift
//  MarqueeFoundation
//
//  Physical display rotation configurations for mounted screens.
//

import Foundation

public enum DisplayOrientationSettings: String, CaseIterable, CustomStringConvertible {
    case landscape = "Landscape"
    case portraitBottomLeft = "Portrait Bottom Left"
    case portraitBottomRight = "Portrait Bottom Right"

    /// Returns the rotation angle in degrees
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

    /// Returns the lowercase string identifier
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
