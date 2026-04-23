//
//  BrandImage.swift
//  MarqueeFoundation
//
//  Brand image asset descriptor for station displays.
//

import Foundation

public struct BrandImage: Codable {
    public var type: BrandImageType
    public var fileName: String
    public var contentType: MediaContentType
    public var reconciled: Bool

    public init(type: BrandImageType, fileName: String, contentType: MediaContentType, reconciled: Bool) {
        self.type = type
        self.fileName = fileName
        self.contentType = contentType
        self.reconciled = reconciled
    }
}
