//
//  BrandImageType.swift
//  MarqueeFoundation
//
//  Brand image classification for station display assets.
//

import Foundation

public enum BrandImageType: String, Codable, Sendable {
    case stationBackground = "Station Desktop Background"
    case demoStationBase = "Demo Station Base"
    case demoStationOverlay = "Demo Station Overlay"

    public var description: String { rawValue }
}
