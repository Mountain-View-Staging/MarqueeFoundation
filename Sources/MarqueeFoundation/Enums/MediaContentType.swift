//
//  MediaContentType.swift
//  MarqueeFoundation
//
//  Media content MIME type for file classification.
//

import Foundation

public enum MediaContentType: String, Codable, Sendable, CaseIterable {
    case mp4Video = "video/mp4"
    case pngImage = "image/png"
    case jpegImage = "image/jpeg"
    case gifImage = "image/gif"
    case webpImage = "image/webp"
    case other = "other"

    public init(fromAPIValue value: String?) {
        guard let value = value else {
            self = .other
            return
        }

        if let match = MediaContentType(rawValue: value) {
            self = match
        } else {
            MarqueeEnumLogger.logUnknownValue(value, forEnum: "MediaContentType")
            self = .other
        }
    }

    public var description: String { rawValue }

    /// Whether this is a video type
    public var isVideo: Bool {
        self == .mp4Video
    }

    /// Whether this is an image type
    public var isImage: Bool {
        switch self {
        case .pngImage, .jpegImage, .gifImage, .webpImage:
            return true
        default:
            return false
        }
    }

    /// File extension for this content type
    public var fileExtension: String {
        switch self {
        case .pngImage: return "png"
        case .jpegImage: return "jpg"
        case .gifImage: return "gif"
        case .webpImage: return "webp"
        case .mp4Video: return "mp4"
        case .other: return "bin"
        }
    }
}
