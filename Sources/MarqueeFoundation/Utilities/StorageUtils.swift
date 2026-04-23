//
//  StorageUtils.swift
//  MarqueeFoundation
//
//  Created by Dustin Nielson
//  Copyright 2026 Dustin Nielson
//
//  Centralized utility for managing cross-platform filesystem storage.
//  Provides a consistent storage strategy across all managers with a
//  standardized directory structure.
//
//  Storage Strategy:
//  - MediaFiles: Application Support (persistent, excluded from backup)
//  - Cartridges: Application Support (persistent, excluded from backup)
//  - ConfigFiles: Application Support (persistent, backed up)
//
//  Version: 1.1.0
//

import Foundation

// MARK: - StorageUtils

/// Centralized utility for managing cross-platform filesystem storage.
///
/// Provides a consistent storage strategy across all managers (MediaFileManager,
/// CartridgeManager, etc.) with a standardized directory structure:
///
/// ```
/// Application Support/
///   └── MVSMarquee/
///       ├── Cartridges/     (for CartridgeManager - excluded from backup)
///       ├── MediaFiles/     (for MediaFileManager - excluded from backup)
///       └── ConfigFiles/    (for configuration data - backed up)
/// ```
///
/// Media files and cartridges are excluded from Time Machine backups since they
/// can be re-downloaded from the server. This prevents large video files from
/// consuming backup storage while ensuring content persists for offline playback.
///
/// This utility ensures a single source of authority for filesystem storage paths,
/// simplifying debugging and maintaining consistency across platforms (macOS, iOS, tvOS).
public enum StorageUtils {

    // MARK: - Error Types

    public enum StorageError: Error, LocalizedError, Sendable {
        case directoryNotFound(String)
        case directoryCreationFailed(path: String, underlyingError: Error)
        case directoryAccessFailed(path: String, underlyingError: Error)

        public var errorDescription: String? {
            switch self {
            case .directoryNotFound(let name):
                return "Could not locate \(name) directory"
            case .directoryCreationFailed(let path, let error):
                return "Failed to create directory at \(path): \(error.localizedDescription)"
            case .directoryAccessFailed(let path, let error):
                return "Failed to access directory at \(path): \(error.localizedDescription)"
            }
        }
    }

    // MARK: - Constants

    private static let baseDirectoryName = "MVSMarquee"

    // MARK: - Public API

    /// Returns the cache directory for a given subdirectory name.
    ///
    /// Uses the system Caches directory which is appropriate for:
    /// - Data that can be regenerated (cartridges, downloaded media)
    /// - Temporary files that don't need backup
    ///
    /// - Parameter subdirectory: Subdirectory name (e.g., "Cartridges", "MediaFiles")
    /// - Returns: URL to the subdirectory within MVSMarquee cache
    /// - Throws: `StorageError` if the directory cannot be created or accessed
    public static func cacheDirectory(subdirectory: String) throws -> URL {
        let fileManager = FileManager.default

        guard let cachesURL = fileManager.urls(
            for: .cachesDirectory,
            in: .userDomainMask
        ).first else {
            throw StorageError.directoryNotFound("Caches")
        }

        let baseURL = cachesURL
            .appendingPathComponent(baseDirectoryName, isDirectory: true)
            .appendingPathComponent(subdirectory, isDirectory: true)

        try createDirectoryIfNeeded(at: baseURL, fileManager: fileManager)

        return baseURL
    }

    /// Returns the application support directory for a given subdirectory name.
    ///
    /// Uses Application Support which is appropriate for:
    /// - Persistent user data
    /// - Configuration files that should be backed up
    ///
    /// - Parameter subdirectory: Subdirectory name (e.g., "ConfigFiles")
    /// - Returns: URL to the subdirectory within MVSMarquee application support
    /// - Throws: `StorageError` if the directory cannot be created or accessed
    public static func applicationSupportDirectory(subdirectory: String) throws -> URL {
        let fileManager = FileManager.default

        guard let appSupportURL = fileManager.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first else {
            throw StorageError.directoryNotFound("Application Support")
        }

        let baseURL = appSupportURL
            .appendingPathComponent(baseDirectoryName, isDirectory: true)
            .appendingPathComponent(subdirectory, isDirectory: true)

        try createDirectoryIfNeeded(at: baseURL, fileManager: fileManager)

        return baseURL
    }

    /// Returns the media files storage directory.
    ///
    /// Used by MediaFileManager for storing downloaded media files (videos, images).
    /// Files are stored in Application Support for persistence and excluded from
    /// Time Machine backups since they can be re-downloaded.
    ///
    /// - Returns: URL to the MediaFiles directory
    /// - Throws: `StorageError` if the directory cannot be created or accessed
    public static func mediaFilesDirectory() throws -> URL {
        let directory = try applicationSupportDirectory(subdirectory: "MediaFiles")
        try excludeFromBackup(directory)
        return directory
    }

    /// Returns the cartridges storage directory.
    ///
    /// Used by CartridgeManager for storing cached cartridge JSON.
    /// Files are stored in Application Support for persistence and excluded from
    /// Time Machine backups since they can be re-fetched from the server.
    ///
    /// - Returns: URL to the Cartridges directory
    /// - Throws: `StorageError` if the directory cannot be created or accessed
    public static func cartridgesDirectory() throws -> URL {
        let directory = try applicationSupportDirectory(subdirectory: "Cartridges")
        try excludeFromBackup(directory)
        return directory
    }

    /// Returns the config files storage directory.
    ///
    /// Used for storing persistent configuration data.
    ///
    /// - Returns: URL to the ConfigFiles directory
    /// - Throws: `StorageError` if the directory cannot be created or accessed
    public static func configFilesDirectory() throws -> URL {
        try applicationSupportDirectory(subdirectory: "ConfigFiles")
    }

    /// Checks if a file exists at the given URL.
    ///
    /// - Parameter url: The URL to check
    /// - Returns: `true` if the file exists, `false` otherwise
    public static func fileExists(at url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path)
    }

    /// Checks if a file exists at the given path string.
    ///
    /// - Parameter path: The file path string to check
    /// - Returns: `true` if the file exists, `false` otherwise
    public static func fileExists(atPath path: String) -> Bool {
        FileManager.default.fileExists(atPath: path)
    }

    /// Removes a file at the given URL.
    ///
    /// - Parameter url: The URL of the file to remove
    /// - Throws: Error if the file cannot be removed
    public static func removeFile(at url: URL) throws {
        try FileManager.default.removeItem(at: url)
    }

    /// Gets the size of a file in bytes.
    ///
    /// - Parameter url: The URL of the file
    /// - Returns: File size in bytes, or nil if the file doesn't exist
    public static func fileSize(at url: URL) -> Int64? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = attributes[.size] as? Int64 else {
            return nil
        }
        return size
    }

    /// Lists all files in a directory.
    ///
    /// - Parameter directoryURL: The directory to list
    /// - Returns: Array of file URLs
    /// - Throws: Error if the directory cannot be read
    public static func contentsOfDirectory(at directoryURL: URL) throws -> [URL] {
        try FileManager.default.contentsOfDirectory(
            at: directoryURL,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        )
    }

    // MARK: - Private Helpers

    /// Excludes a directory from Time Machine and other backups.
    ///
    /// This is appropriate for downloadable content like media files that can
    /// be re-fetched from the server if needed.
    ///
    /// - Parameter url: The directory URL to exclude from backups
    /// - Throws: `StorageError` if the exclusion flag cannot be set
    private static func excludeFromBackup(_ url: URL) throws {
        var resourceValues = URLResourceValues()
        resourceValues.isExcludedFromBackup = true

        var mutableURL = url
        do {
            try mutableURL.setResourceValues(resourceValues)
        } catch {
            throw StorageError.directoryAccessFailed(
                path: url.path,
                underlyingError: error
            )
        }
    }

    private static func createDirectoryIfNeeded(at url: URL, fileManager: FileManager) throws {
        let path = url.path

        var isDirectory: ObjCBool = false
        let exists = fileManager.fileExists(atPath: path, isDirectory: &isDirectory)

        if exists {
            guard isDirectory.boolValue else {
                throw StorageError.directoryAccessFailed(
                    path: path,
                    underlyingError: NSError(
                        domain: "StorageUtils",
                        code: -1,
                        userInfo: [NSLocalizedDescriptionKey: "Path exists but is not a directory"]
                    )
                )
            }
            return
        }

        do {
            try fileManager.createDirectory(
                at: url,
                withIntermediateDirectories: true,
                attributes: nil
            )
        } catch {
            throw StorageError.directoryCreationFailed(path: path, underlyingError: error)
        }
    }
}

// MARK: - Legacy Compatibility

/// Singleton wrapper for backward compatibility with existing code.
/// Prefer using the static methods on StorageUtils directly.
public final class StorageUtilsCompat: @unchecked Sendable {

    /// Shared singleton instance
    public static let shared = StorageUtilsCompat()

    private init() {}

    /// Returns the media files storage directory.
    public func getMediaFilesDirectory() throws -> URL {
        try StorageUtils.mediaFilesDirectory()
    }

    /// Returns the config files storage directory.
    public func getConfigFilesDirectory() throws -> URL {
        try StorageUtils.configFilesDirectory()
    }

    /// Checks if a file exists at the given URL.
    public func fileExists(at url: URL) -> Bool {
        StorageUtils.fileExists(at: url)
    }

    /// Checks if a file exists at the given path.
    public func fileExists(atPath path: String) -> Bool {
        StorageUtils.fileExists(atPath: path)
    }
}
