//
//  EntityType.swift
//  MarqueeFoundation
//
//  The `_type` discriminator for all Marquee entity types.
//

import Foundation

public enum EntityType: String, Codable, Sendable, CaseIterable {
    case project = "project"
    case projectConfig = "projectConfig"
    case venue = "venue"
    case mediaFile = "mediaFile"
    case mediaItem = "mediaItem"
    case mediaSet = "mediaSet"
    case session = "session"
    case sessionSet = "sessionSet"
    case playlist = "playlist"
    case demoStation = "demoStation"
    case screen = "screen"
    case scheduledItem = "scheduledItem"
    case cartridge = "cartridge"
    case cartridgeConfig = "cartridgeConfig"
    case other = "other"

    public init(fromAPIValue value: String?) {
        guard let value = value else {
            self = .other
            return
        }

        if let match = EntityType(rawValue: value) {
            self = match
        } else {
            MarqueeEnumLogger.logUnknownValue(value, forEnum: "EntityType")
            self = .other
        }
    }

    public var description: String { rawValue }
}
