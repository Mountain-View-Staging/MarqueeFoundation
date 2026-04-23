//
//  MediaFileAvailabilityChecker.swift
//  MarqueeFoundation
//
//  Protocol for checking if media files are available locally.
//  Extracted from PlaylistManager.swift for use by MarqueeFoundation consumers.
//
//  Version: 1.0.0
//

import Foundation

// MARK: - File Availability Checker

/// Protocol for checking if media files are available locally.
/// Implement this to enable file availability filtering in PlaylistManager.
public protocol MediaFileAvailabilityChecker: AnyObject {
    /// Check if a media file is available locally for playback.
    ///
    /// - Parameter mediaFileId: The media file ID to check
    /// - Returns: true if the file is available, false if not yet downloaded
    func isMediaFileAvailable(mediaFileId: Int64) -> Bool

    /// Check if a media file is available by filename.
    ///
    /// - Parameter filename: The filename to check
    /// - Returns: true if the file is available, false if not yet downloaded
    func isFileAvailable(filename: String) -> Bool
}
