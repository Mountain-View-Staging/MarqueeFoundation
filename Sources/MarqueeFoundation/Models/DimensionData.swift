//
//  DimensionData.swift
//  MarqueeFoundation
//
//  Screen dimension configuration for rendering.
//

import Foundation

public struct DimensionData: Codable, Equatable, Sendable {
    public let width: Int
    public let height: Int
    public let orientation: String

    public init(width: Int, height: Int, orientation: String) {
        self.width = width
        self.height = height
        self.orientation = orientation
    }
}
