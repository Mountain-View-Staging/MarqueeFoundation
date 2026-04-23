//
//  MediaFileModels.swift
//  MarqueeFoundation
//
//  Created by Dustin Nielson
//  Copyright 2026 Dustin Nielson
//
//  Supporting models for MediaFileManager.
//
//  Version: 1.0.0
//

import Foundation

// MARK: - MediaFileManagerConfig

/// Configuration for MediaFileManager initialization
public struct MediaFileManagerConfig: Codable, Equatable, Sendable {
    /// Base origin URL for media file downloads (S3 bucket without project ID)
    public var mediaBaseOriginURL: String?

    /// Full base URL for media file downloads (includes project ID path)
    public var mediaBaseURL: String?

    /// Maximum retry attempts for failed downloads
    public let maxRetryAttempts: Int

    /// Initial delay before first retry (seconds)
    public let initialRetryDelay: TimeInterval

    /// Maximum delay between retries (seconds)
    public let maxRetryDelay: TimeInterval

    /// Timeout for individual HTTP requests (seconds)
    public let requestTimeout: TimeInterval

    /// Timeout for entire resource download (seconds)
    public let resourceTimeout: TimeInterval

    /// Maximum concurrent downloads
    public let maxConcurrentDownloads: Int

    public init(
        mediaBaseOriginURL: String = "https://s3.us-west-1.amazonaws.com/media-library.mvsmarquee.com",
        mediaBaseURL: String = "",
        maxRetryAttempts: Int = 5,
        initialRetryDelay: TimeInterval = 10,
        maxRetryDelay: TimeInterval = 60,
        requestTimeout: TimeInterval = 30,
        resourceTimeout: TimeInterval = 300,
        maxConcurrentDownloads: Int = 4
    ) {
        self.mediaBaseOriginURL = mediaBaseOriginURL
        self.mediaBaseURL = mediaBaseURL
        self.maxRetryAttempts = maxRetryAttempts
        self.initialRetryDelay = initialRetryDelay
        self.maxRetryDelay = maxRetryDelay
        self.requestTimeout = requestTimeout
        self.resourceTimeout = resourceTimeout
        self.maxConcurrentDownloads = maxConcurrentDownloads
    }

    /// Default configuration
    public static let `default` = MediaFileManagerConfig()
}

// MARK: - MediaFileRetryItem

/// Represents an item in the download retry queue
public struct MediaFileRetryItem: Codable, Equatable, Sendable {
    /// Filename of the media file
    public let filename: String

    /// Full download URI
    public let uri: String

    /// Number of retry attempts made
    public var retryCount: Int

    /// Scheduled time for next retry attempt
    public var nextRetryAt: Date

    /// When the item was first added to retry queue
    public let addedAt: Date

    /// Reason for the download failure
    public let reason: MediaFileDownloadFailureReason

    public init(
        filename: String,
        uri: String,
        retryCount: Int = 0,
        nextRetryAt: Date = Date(),
        addedAt: Date = Date(),
        reason: MediaFileDownloadFailureReason = .downloadInterrupted
    ) {
        self.filename = filename
        self.uri = uri
        self.retryCount = retryCount
        self.nextRetryAt = nextRetryAt
        self.addedAt = addedAt
        self.reason = reason
    }
}

// MARK: - MediaFileDownloadFailureReason

/// Reasons why a download failed and needs to be retried
public enum MediaFileDownloadFailureReason: Codable, Equatable, Sendable {
    case invalidURL
    case networkTimeout
    case serverError(statusCode: Int)
    case downloadInterrupted
    case fileWriteError
    case noInternetConnection

    /// Human-readable description
    public var description: String {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .networkTimeout:
            return "Network timeout"
        case .serverError(let code):
            return "Server error (HTTP \(code))"
        case .downloadInterrupted:
            return "Download interrupted"
        case .fileWriteError:
            return "File write error"
        case .noInternetConnection:
            return "No internet connection"
        }
    }

    /// Suggested initial delay for this type of error
    public var suggestedDelay: TimeInterval {
        switch self {
        case .invalidURL:
            return 60  // URL unlikely to change soon
        case .networkTimeout:
            return 10
        case .serverError(let code) where code >= 500:
            return 15  // Server issue - give more time
        case .serverError:
            return 30  // Client error - longer delay
        case .downloadInterrupted:
            return 5   // Quick retry for interrupted downloads
        case .fileWriteError:
            return 10
        case .noInternetConnection:
            return 30  // Wait for connectivity
        }
    }

    // MARK: - Codable

    private enum CodingKeys: String, CodingKey {
        case type
        case statusCode
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)

        switch type {
        case "invalidURL":
            self = .invalidURL
        case "networkTimeout":
            self = .networkTimeout
        case "serverError":
            let code = try container.decode(Int.self, forKey: .statusCode)
            self = .serverError(statusCode: code)
        case "downloadInterrupted":
            self = .downloadInterrupted
        case "fileWriteError":
            self = .fileWriteError
        case "noInternetConnection":
            self = .noInternetConnection
        default:
            self = .downloadInterrupted
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        switch self {
        case .invalidURL:
            try container.encode("invalidURL", forKey: .type)
        case .networkTimeout:
            try container.encode("networkTimeout", forKey: .type)
        case .serverError(let code):
            try container.encode("serverError", forKey: .type)
            try container.encode(code, forKey: .statusCode)
        case .downloadInterrupted:
            try container.encode("downloadInterrupted", forKey: .type)
        case .fileWriteError:
            try container.encode("fileWriteError", forKey: .type)
        case .noInternetConnection:
            try container.encode("noInternetConnection", forKey: .type)
        }
    }
}

// MARK: - MediaFileSyncResult

/// Result of a sync operation
public struct MediaFileSyncResult: Equatable, Sendable {
    /// Number of files successfully downloaded
    public let downloaded: Int

    /// Number of files skipped (already exist locally)
    public let skipped: Int

    /// Number of files that failed to download
    public let failed: Int

    /// Total files processed
    public var total: Int { downloaded + skipped + failed }

    /// Whether the sync was completely successful
    public var isComplete: Bool { failed == 0 }

    public init(downloaded: Int, skipped: Int, failed: Int) {
        self.downloaded = downloaded
        self.skipped = skipped
        self.failed = failed
    }
}

// MARK: - MediaFileManagerError

/// Errors that can occur during MediaFileManager operations
public enum MediaFileManagerError: LocalizedError, Equatable, Sendable {
    /// Invalid URL provided for media download
    case invalidURL(String)

    /// Server returned invalid HTTP response
    case invalidResponse(statusCode: Int?)

    /// Network error during request
    case networkError(description: String)

    /// Failed to download media file
    case downloadFailed(filename: String, reason: String)

    /// Maximum retries exceeded for file download
    case maxRetriesExceeded(filename: String, attempts: Int)

    /// File system error (access, permissions, space)
    case fileSystemError(path: String, reason: String)

    /// Manager not properly initialized
    case notInitialized(reason: String)

    /// Sync operation already in progress
    case syncInProgress

    public var errorDescription: String? {
        switch self {
        case .invalidURL(let url):
            return "Invalid URL: \(url)"
        case .invalidResponse(let statusCode):
            if let code = statusCode {
                return "Invalid HTTP response (status: \(code))"
            }
            return "Invalid HTTP response from server"
        case .networkError(let description):
            return "Network error: \(description)"
        case .downloadFailed(let filename, let reason):
            return "Download failed for '\(filename)': \(reason)"
        case .maxRetriesExceeded(let filename, let attempts):
            return "Max retries (\(attempts)) exceeded for file: \(filename)"
        case .fileSystemError(let path, let reason):
            return "File system error at '\(path)': \(reason)"
        case .notInitialized(let reason):
            return "MediaFileManager not initialized: \(reason)"
        case .syncInProgress:
            return "Sync operation already in progress"
        }
    }

    /// Whether this error is recoverable via retry
    public var isRecoverable: Bool {
        switch self {
        case .networkError, .downloadFailed:
            return true
        case .invalidResponse(statusCode: let code) where (code ?? 0) >= 500:
            return true
        default:
            return false
        }
    }

    // MARK: - Equatable

    public static func == (lhs: MediaFileManagerError, rhs: MediaFileManagerError) -> Bool {
        switch (lhs, rhs) {
        case (.invalidURL(let l), .invalidURL(let r)):
            return l == r
        case (.invalidResponse(let l), .invalidResponse(let r)):
            return l == r
        case (.networkError(let l), .networkError(let r)):
            return l == r
        case (.downloadFailed(let lf, let lr), .downloadFailed(let rf, let rr)):
            return lf == rf && lr == rr
        case (.maxRetriesExceeded(let lf, let la), .maxRetriesExceeded(let rf, let ra)):
            return lf == rf && la == ra
        case (.fileSystemError(let lp, let lr), .fileSystemError(let rp, let rr)):
            return lp == rp && lr == rr
        case (.notInitialized(let l), .notInitialized(let r)):
            return l == r
        case (.syncInProgress, .syncInProgress):
            return true
        default:
            return false
        }
    }
}

// NOTE: BrandingAssetType and BrandingAssetAvailability are defined in
// Protocols/MediaFileManagerDelegate.swift
