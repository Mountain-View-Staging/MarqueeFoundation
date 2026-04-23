//
//  DisplayType.swift
//  MarqueeFoundation
//
//  Standard display resolution presets for screen configuration.
//

import Foundation
import CoreGraphics

public enum DisplayType: String, CaseIterable, CustomStringConvertible {
    case DOUBLEHD = "Double HD 7680x4320 Aspect Ratio(16/9)"
    case SUPERHD = "Super HD 7680x2160 Aspect Ratio(21/9)"
    case UHD = "Ultra HD 3840x2160 Aspect Ratio(16/9)"
    case HD = "Standard 1920x1080 Aspect Ratio(16/9)"
    case IPAD = "iPad Pro Aspect Ratio(4/3)"
    case IPHONE = "iPhone 1125x2436  Aspect Ratio(10/16)"
    case OTHER = "Other"

    /// Returns the pixel dimensions for this display type
    public var raw: CGSize? {
        switch self {
        case .DOUBLEHD:
            return CGSize(width: 7680, height: 4320)
        case .SUPERHD:
            return CGSize(width: 7680, height: 2160)
        case .HD:
            return CGSize(width: 1920, height: 1080)
        case .UHD:
            return CGSize(width: 3840, height: 2160)
        case .IPAD:
            return CGSize(width: 2388, height: 1668)
        case .IPHONE:
            return CGSize(width: 1125, height: 2436)
        default:
            return nil
        }
    }

    public var description: String { rawValue }
}
