//
//  RenderItem.swift
//  MarqueeFoundation
//
//  Content routing model for the Marquee rendering pipeline.
//  Carries resolved rendering information that consumer apps use
//  to route content to image, video, or sessionSet processing.
//
//  Created by MarqueeKit resolution from PlaylistCurrentItemResult.
//  Consumer apps switch on renderType to determine how to display content.
//

import Foundation

// MARK: - RenderItem

public struct RenderItem: Sendable {

    /// How this content should be rendered — determines the processing pipeline.
    /// Maps to PlaylistRenderType which covers all content formats:
    /// .jpegImage, .pngImage, .webpImage → image processing
    /// .mp4Video → video playback
    /// .sessionSet → session/conference rendering
    /// .linkSet → web content (future)
    /// .other → unknown/unsupported
    public let renderType: PlaylistRenderType

    /// Media filename from the cartridge manifest (nil for sessionSet).
    /// This is the S3 object key / local filename, not a full path.
    public let mediaFilename: String?

    /// MIME type of the media file (nil for sessionSet).
    public let mediaContentType: MediaContentType?

    /// Display duration in seconds before requesting next content.
    /// For images: configured display duration (default 8s).
    /// For videos: actual video duration.
    /// For sessionSets: base duration hint (consumer may paginate).
    public let duration: TimeInterval

    /// Source item ID (mediaFileId for media content, sessionSetId for sessions).
    public let itemId: Int64

    /// Local file URL for downloaded media.
    /// Resolved at creation time by MarqueeKit so consumer apps
    /// don't need coordinator access for file resolution.
    /// Nil for sessionSet content, chunked video, or if the file hasn't been downloaded yet.
    public let localURL: URL?

    /// Ordered local file URLs for chunked video content.
    /// When renderType == .chunkedVideo, the consumer should use VideoMerge.compose(urls:)
    /// to create a single AVPlayerItem from these URLs.
    /// Nil for all non-chunked content types.
    public let chunkedMediaFileURLs: [URL]?

    // MARK: - Transparency & Backing

    /// Whether this content has transparency (alpha channel) requiring a backing layer.
    /// When true, the consumer should composite this content over the backing layer.
    /// Nil means the information was not available (treat as false).
    public let hasTransparency: Bool?

    /// Media file ID for the backing layer behind transparent content.
    /// For media items: sourced from ContentItem.backingMediaFileId.
    /// For session sets: sourced from ContentItem.brandingMediaFileId.
    /// Nil if no backing is needed (opaque content) or not specified.
    public let backingMediaFileId: Int64?

    /// Pre-resolved local URL for the backing media file.
    /// Provided at creation time by MarqueeKit so consumer apps
    /// don't need coordinator access for backing file resolution.
    /// Nil if backing is not needed or the file hasn't been downloaded yet.
    public let backingLocalURL: URL?

    // MARK: - Logo Layer

    /// Media file ID for the logo/watermark layer composited over content.
    /// For session sets: resolution chain ContentItem.logoMediaFileId → defaultLogo[orientation] → nil.
    /// For media items: resolution chain defaultLogo[orientation] → nil (future: per-item override).
    /// Nil if no logo is needed.
    public let logoMediaFileId: Int64?

    /// Pre-resolved local URL for the logo media file.
    /// Provided at creation time by MarqueeKit so consumer apps
    /// don't need coordinator access for logo file resolution.
    /// Nil if no logo is specified or the file hasn't been downloaded yet.
    public let logoLocalURL: URL?

    // MARK: - Initialization

    public init(
        renderType: PlaylistRenderType,
        mediaFilename: String? = nil,
        mediaContentType: MediaContentType? = nil,
        duration: TimeInterval = 8.0,
        itemId: Int64,
        localURL: URL? = nil,
        chunkedMediaFileURLs: [URL]? = nil,
        hasTransparency: Bool? = nil,
        backingMediaFileId: Int64? = nil,
        backingLocalURL: URL? = nil,
        logoMediaFileId: Int64? = nil,
        logoLocalURL: URL? = nil
    ) {
        self.renderType = renderType
        self.mediaFilename = mediaFilename
        self.mediaContentType = mediaContentType
        self.duration = duration
        self.itemId = itemId
        self.localURL = localURL
        self.chunkedMediaFileURLs = chunkedMediaFileURLs
        self.hasTransparency = hasTransparency
        self.backingMediaFileId = backingMediaFileId
        self.backingLocalURL = backingLocalURL
        self.logoMediaFileId = logoMediaFileId
        self.logoLocalURL = logoLocalURL
    }

    // MARK: - Convenience

    /// Whether this is an image content type (PNG, JPEG, WebP)
    public var isImage: Bool {
        switch renderType {
        case .jpegImage, .pngImage, .webpImage:
            return true
        default:
            return false
        }
    }

    /// Whether this is a video content type (single file or chunked)
    public var isVideo: Bool {
        renderType == .mp4Video || renderType == .chunkedVideo
    }

    /// Whether this is a chunked video requiring VideoMerge composition
    public var isChunkedVideo: Bool {
        renderType == .chunkedVideo
    }

    /// Whether this is a session set
    public var isSessionSet: Bool {
        renderType == .sessionSet
    }

    /// Whether the local file is available for rendering
    public var isFileAvailable: Bool {
        localURL != nil
    }

    /// Whether this content needs a backing layer for compositing.
    /// True when the content is marked transparent and a backing media file is specified.
    public var needsBacking: Bool {
        (hasTransparency == true) && backingMediaFileId != nil
    }

    /// Whether the backing file is downloaded and available for rendering.
    public var isBackingAvailable: Bool {
        backingLocalURL != nil
    }

    /// Whether a logo layer should be composited over content.
    public var hasLogo: Bool {
        logoMediaFileId != nil
    }

    /// Whether the logo file is downloaded and available for rendering.
    public var isLogoAvailable: Bool {
        logoLocalURL != nil
    }
}
