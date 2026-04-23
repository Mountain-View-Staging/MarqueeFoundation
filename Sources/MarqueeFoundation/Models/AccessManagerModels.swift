//
//  AccessManagerModels.swift
//  MarqueeFoundation
//
//  Created by Dustin Nielson
//  Copyright 2026 Dustin Nielson
//
//  Models for decoding Access Manager API responses.
//  Used in the device authentication flow to redeem access codes
//  and resolve screen IDs.
//
//  API Endpoints:
//  - GET /api/access-manager/{accessCode} -> AccessCodeResponse
//  - GET /api/access-manager/{projectId}/{screenCode} -> ScreenCodeResponse
//  - GET /api/cartridge/{projectId}/{screenId} -> CartridgeResponse
//
//  Consumer Flow:
//  1. Redeem accessCode -> get projectId + token + config
//  2. Lookup screenCode -> get screenId
//  3. Fetch cartridge via /api/cartridge/{projectId}/{screenId}
//

import Foundation

// MARK: - AccessCodeResponse

/// Response from GET /api/access-manager/{accessCode}
/// Contains project ID, JWT token, and configuration for consumer devices.
public struct AccessCodeResponse: Codable, Sendable {
    /// Project ID for subsequent API calls
    public let projectId: Int64

    /// JWT token for authentication (expires in 100 minutes)
    public let token: String

    /// Project configuration with resolved background fileNames
    public let config: AccessManagerProjectConfig

    // MARK: Memberwise Initializer

    public init(projectId: Int64, token: String, config: AccessManagerProjectConfig) {
        self.projectId = projectId
        self.token = token
        self.config = config
    }

    // MARK: Computed Properties

    /// Token expiration date (approximate, based on 100 minute expiry)
    public var tokenExpiresAt: Date {
        // Token is issued with 100 minute expiry
        Date().addingTimeInterval(100 * 60)
    }
}

// MARK: - AccessManagerProjectConfig

/// Project configuration delivered to consumer devices (V2 format).
/// Contains media library path, timezone, and default layer configurations.
public struct AccessManagerProjectConfig: Codable, Sendable, Equatable {
    /// Project display name (e.g., "Governor Forum")
    public let projectName: String?

    /// Base URL for constructing media file URLs
    /// Example: "https://s3.us-west-1.amazonaws.com/media-library.mvsmarquee.com"
    public let mediaLibraryPath: String?

    /// Time format preference ("12hr" or "24hr")
    public let timeFormat: String?

    /// Project timezone (e.g., "America/Los_Angeles")
    public let timezone: String?

    /// Default background configuration (portrait/landscape media file IDs)
    public let defaultBackground: OrientationPair?

    /// Default backing configuration
    public let defaultBacking: OrientationPair?

    /// Default overlay configuration
    public let defaultOverlay: OrientationPair?

    /// Default logo configuration
    public let defaultLogo: OrientationPair?

    // MARK: Memberwise Initializer

    public init(
        projectName: String? = nil,
        mediaLibraryPath: String? = nil,
        timeFormat: String? = nil,
        timezone: String? = nil,
        defaultBackground: OrientationPair? = nil,
        defaultBacking: OrientationPair? = nil,
        defaultOverlay: OrientationPair? = nil,
        defaultLogo: OrientationPair? = nil
    ) {
        self.projectName = projectName
        self.mediaLibraryPath = mediaLibraryPath
        self.timeFormat = timeFormat
        self.timezone = timezone
        self.defaultBackground = defaultBackground
        self.defaultBacking = defaultBacking
        self.defaultOverlay = defaultOverlay
        self.defaultLogo = defaultLogo
    }

    // MARK: Computed Properties

    /// Time format as enum
    public var timeFormatEnum: TimeFormat {
        switch timeFormat {
        case "24hr": return .twentyFourHour
        default: return .twelveHour
        }
    }

    /// Whether a default background is configured
    public var hasDefaultBackground: Bool {
        defaultBackground?.portrait != nil || defaultBackground?.landscape != nil
    }

    /// Get default background media file ID for the specified orientation
    public func defaultBackgroundId(for orientation: Orientation) -> Int64? {
        switch orientation {
        case .portrait:
            return defaultBackground?.portrait
        case .landscape, .square, .other:
            return defaultBackground?.landscape
        }
    }
}

// MARK: - ScreenCodeResponse

/// Response from GET /api/access-manager/{projectId}/{screenCode}
/// Contains the screen ID for cartridge retrieval.
public struct ScreenCodeResponse: Codable, Sendable {
    /// Screen ID for cartridge lookup
    public let screenId: Int64
}

// MARK: - CartridgeResponse

/// Response from GET /api/cartridge/{projectId}/{screenId}
/// Contains the cartridge with caching metadata.
public struct CartridgeResponse: Codable, Sendable {
    /// Whether the request was successful
    public let success: Bool

    /// The cartridge data (present when success = true)
    public let cartridge: Cartridge?

    /// ETag for caching (use with If-None-Match header)
    public let etag: String?

    /// Generation metadata
    public let metadata: CartridgeResponseMetadata?

    /// Error information (present when success = false)
    public let error: CartridgeErrorInfo?
}

/// Metadata returned with cartridge response
public struct CartridgeResponseMetadata: Codable, Sendable {
    /// When the cartridge was generated (Unix ms)
    public let generatedAt: Int64?

    /// Screen ID
    public let screenId: Int64?

    /// Project ID
    public let projectId: Int64?

    /// Generation date
    public var generatedDate: Date? {
        guard let ts = generatedAt else { return nil }
        return Date(timeIntervalSince1970: TimeInterval(ts) / 1000)
    }
}

/// Error information when cartridge retrieval fails
public struct CartridgeErrorInfo: Codable, Sendable {
    /// Error code (e.g., "CARTRIDGE_NOT_FOUND")
    public let code: String?

    /// Human-readable error message
    public let message: String?

    /// Additional error details
    public let details: CartridgeErrorDetails?
}

/// Additional details for cartridge errors
public struct CartridgeErrorDetails: Codable, Sendable {
    public let projectId: Int64?
    public let screenId: Int64?
}

// MARK: - Not Modified Response

/// Response when cartridge hasn't changed (304 Not Modified equivalent)
public struct CartridgeNotModifiedResponse: Codable, Sendable {
    /// HTTP status code (304)
    public let statusCode: Int?

    /// Whether the cached version is still valid
    public let notModified: Bool?

    /// ETag of the current version
    public let etag: String?

    /// Check if this is a not-modified response
    public var isNotModified: Bool {
        notModified == true || statusCode == 304
    }
}

// MARK: - JSON Decoding Helpers

extension AccessCodeResponse {
    /// Decode from JSON data
    public static func from(jsonData: Data) throws -> AccessCodeResponse {
        let decoder = JSONDecoder()
        return try decoder.decode(AccessCodeResponse.self, from: jsonData)
    }

    /// Decode from JSON string
    public static func from(jsonString: String) throws -> AccessCodeResponse {
        guard let data = jsonString.data(using: .utf8) else {
            throw AccessManagerError.invalidJSON("Failed to convert string to data")
        }
        return try from(jsonData: data)
    }
}

extension ScreenCodeResponse {
    /// Decode from JSON data
    public static func from(jsonData: Data) throws -> ScreenCodeResponse {
        let decoder = JSONDecoder()
        return try decoder.decode(ScreenCodeResponse.self, from: jsonData)
    }

    /// Decode from JSON string
    public static func from(jsonString: String) throws -> ScreenCodeResponse {
        guard let data = jsonString.data(using: .utf8) else {
            throw AccessManagerError.invalidJSON("Failed to convert string to data")
        }
        return try from(jsonData: data)
    }
}

extension CartridgeResponse {
    /// Decode from JSON data
    public static func from(jsonData: Data) throws -> CartridgeResponse {
        let decoder = JSONDecoder()
        return try decoder.decode(CartridgeResponse.self, from: jsonData)
    }

    /// Decode from JSON string
    public static func from(jsonString: String) throws -> CartridgeResponse {
        guard let data = jsonString.data(using: .utf8) else {
            throw AccessManagerError.invalidJSON("Failed to convert string to data")
        }
        return try from(jsonData: data)
    }

    /// Check if this response indicates the cartridge wasn't found
    public var isNotFound: Bool {
        !success && error?.code == "CARTRIDGE_NOT_FOUND"
    }
}

// MARK: - Errors

/// Access Manager related errors
public enum AccessManagerError: Error, LocalizedError, Sendable {
    case invalidJSON(String)
    case invalidAccessCode
    case screenNotFound(String)
    case cartridgeNotFound(Int64, Int64)
    case networkError(String)
    case unauthorized

    public var errorDescription: String? {
        switch self {
        case .invalidJSON(let message):
            return "Invalid JSON: \(message)"
        case .invalidAccessCode:
            return "Invalid access code"
        case .screenNotFound(let code):
            return "Screen not found: \(code)"
        case .cartridgeNotFound(let projectId, let screenId):
            return "Cartridge not found for project \(projectId), screen \(screenId)"
        case .networkError(let description):
            return "Network error: \(description)"
        case .unauthorized:
            return "Unauthorized - token may be expired"
        }
    }
}

// MARK: - URL Construction Helpers

extension AccessCodeResponse {
    /// Construct a media file URL from a fileName
    /// - Parameter fileName: The media file name (e.g., "uuid.png")
    /// - Returns: Full URL or nil if mediaLibraryPath is not set
    public func mediaURL(for fileName: String) -> URL? {
        guard let basePath = config.mediaLibraryPath else { return nil }
        return URL(string: "\(basePath)/\(projectId)/\(fileName)")
    }

    /// Get the default background media file ID for the specified orientation
    public func defaultBackgroundId(for orientation: Orientation) -> Int64? {
        config.defaultBackgroundId(for: orientation)
    }
}

// MARK: - Device Authentication Context

/// Holds the authentication context for a consumer device session.
/// Created after successfully redeeming an access code.
///
/// Conforms to Codable for persistence across app launches (cold start support).
public struct DeviceAuthContext: Codable, Sendable {
    /// Project ID
    public let projectId: Int64

    /// JWT token for API authentication
    public let token: String

    /// Project configuration
    public let config: AccessManagerProjectConfig

    /// Screen ID (set after screen code lookup)
    public var screenId: Int64?

    /// When this context was created
    public let createdAt: Date

    /// When the token expires (100 minutes from creation)
    public let tokenExpiresAt: Date

    /// Initialize from access code response
    public init(from response: AccessCodeResponse) {
        self.projectId = response.projectId
        self.token = response.token
        self.config = response.config
        self.screenId = nil
        self.createdAt = Date()
        self.tokenExpiresAt = Date().addingTimeInterval(100 * 60) // 100 minutes
    }

    /// Initialize with all fields (for decoding/testing)
    public init(
        projectId: Int64,
        token: String,
        config: AccessManagerProjectConfig,
        screenId: Int64?,
        createdAt: Date,
        tokenExpiresAt: Date
    ) {
        self.projectId = projectId
        self.token = token
        self.config = config
        self.screenId = screenId
        self.createdAt = createdAt
        self.tokenExpiresAt = tokenExpiresAt
    }

    /// Update with screen ID after lookup
    public func withScreenId(_ screenId: Int64) -> DeviceAuthContext {
        DeviceAuthContext(
            projectId: projectId,
            token: token,
            config: config,
            screenId: screenId,
            createdAt: createdAt,
            tokenExpiresAt: tokenExpiresAt
        )
    }

    /// Authorization header value for API requests
    public var authorizationHeader: String {
        "Bearer \(token)"
    }

    /// Check if context is complete (has screen ID)
    /// - Note: Alias for `hasScreen` - both properties indicate screen-based client
    public var isComplete: Bool {
        screenId != nil
    }

    /// Check if this is a screen-based client (has screen ID)
    /// - Note: Screenless clients have nil screenId and use config directly
    public var hasScreen: Bool {
        screenId != nil
    }

    /// Check if the token has expired
    public var isTokenExpired: Bool {
        Date() >= tokenExpiresAt
    }

    /// Check if the token is expiring within the specified interval
    /// - Parameter interval: Time interval in seconds (default: 10 minutes)
    /// - Returns: true if token expires within the interval
    public func isTokenExpiring(within interval: TimeInterval = 600) -> Bool {
        Date().addingTimeInterval(interval) >= tokenExpiresAt
    }

    /// Time remaining until token expires (negative if expired)
    public var tokenTimeRemaining: TimeInterval {
        tokenExpiresAt.timeIntervalSinceNow
    }

    /// Construct cartridge URL path
    public var cartridgePath: String? {
        guard let screenId = screenId else { return nil }
        return "/api/cartridge/\(projectId)/\(screenId)"
    }

    /// Get the default background media file ID for the specified orientation
    public func defaultBackgroundId(for orientation: Orientation) -> Int64? {
        config.defaultBackgroundId(for: orientation)
    }

    /// Construct a media file URL from a fileName
    /// - Parameter fileName: The media file name (e.g., "uuid.png")
    /// - Returns: Full URL or nil if mediaLibraryPath is not set
    public func mediaURL(for fileName: String) -> URL? {
        guard let basePath = config.mediaLibraryPath else { return nil }
        return URL(string: "\(basePath)/\(projectId)/\(fileName)")
    }
}

// MARK: - Device Configuration (Persistence)

/// Represents the saved device configuration for cold start scenarios.
///
/// Consumer apps should persist this configuration to enable:
/// - Immediate playback on app launch using cached data
/// - Background refresh to update content without interruption
/// - Graceful token refresh handling
///
/// Usage:
/// ```swift
/// // Save after successful initialization
/// let config = DeviceConfiguration(
///     accessCode: "MVSDEV",
///     screenCode: "dd44",
///     authContext: context,
///     cartridgeVersion: cartridge.updated
/// )
/// try saveToUserDefaults(config)
///
/// // Resume on cold start
/// if let saved = loadFromUserDefaults() {
///     coordinator.resumeFromCache(savedConfig: saved)
/// }
/// ```
public struct DeviceConfiguration: Codable, Sendable {
    /// Access code used for authentication
    public let accessCode: String

    /// Screen code for content targeting
    public let screenCode: String

    /// Authentication context with token and config
    public let authContext: DeviceAuthContext

    /// When this configuration was saved
    public let savedAt: Date

    /// Cached cartridge version (updated timestamp)
    /// Used to determine if cached cartridge matches saved config
    public let cartridgeVersion: Int64?

    /// Initialize a new device configuration
    public init(
        accessCode: String,
        screenCode: String,
        authContext: DeviceAuthContext,
        cartridgeVersion: Int64? = nil
    ) {
        self.accessCode = accessCode
        self.screenCode = screenCode
        self.authContext = authContext
        self.savedAt = Date()
        self.cartridgeVersion = cartridgeVersion
    }

    /// Check if the saved configuration is still valid for immediate use
    /// - Returns: true if token is not expired
    public var isValid: Bool {
        !authContext.isTokenExpired
    }

    /// Check if token refresh is needed before making API calls
    /// - Parameter buffer: Time buffer in seconds (default: 10 minutes)
    /// - Returns: true if token is expiring soon
    public func needsTokenRefresh(buffer: TimeInterval = 600) -> Bool {
        authContext.isTokenExpiring(within: buffer)
    }

    /// How long ago this configuration was saved
    public var age: TimeInterval {
        Date().timeIntervalSince(savedAt)
    }

    /// Check if configuration is stale (older than specified interval)
    /// - Parameter maxAge: Maximum age in seconds (default: 24 hours)
    /// - Returns: true if configuration is older than maxAge
    public func isStale(maxAge: TimeInterval = 86400) -> Bool {
        age > maxAge
    }
}
