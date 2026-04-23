//
//  CartridgeManagerModels.swift
//  MarqueeFoundation
//
//  Created by Dustin Nielson
//  Copyright 2026 Dustin Nielson
//
//  Model types extracted from CartridgeManager.swift.
//  Contains error types, fetch result, and fetch source.
//
//  Version: 2.1.0
//

import Foundation

// MARK: - Fetch Result

/// Result of a cartridge fetch operation
public struct CartridgeFetchResult: Sendable {
    /// The fetched cartridge
    public let cartridge: Cartridge

    /// Whether the cartridge was updated since last fetch
    public let wasUpdated: Bool

    /// Where the cartridge came from
    public let source: CartridgeFetchSource

    /// Cartridge version (updated timestamp)
    public var version: Int64 {
        cartridge.updated
    }

    // MARK: Memberwise Initializer

    public init(cartridge: Cartridge, wasUpdated: Bool, source: CartridgeFetchSource) {
        self.cartridge = cartridge
        self.wasUpdated = wasUpdated
        self.source = source
    }
}

/// Source of a fetched cartridge
public enum CartridgeFetchSource: Sendable {
    /// Fetched from network
    case network

    /// Returned from local cache (304 Not Modified)
    case cache

    /// Returned from cache as fallback due to network error
    case cacheFallback(error: CartridgeManagerError)

    /// Whether this was a network fallback (not a normal cache hit)
    public var isNetworkFallback: Bool {
        if case .cacheFallback = self { return true }
        return false
    }

    /// The error that triggered fallback (nil if not a fallback)
    public var fallbackError: CartridgeManagerError? {
        if case .cacheFallback(let error) = self { return error }
        return nil
    }
}

// MARK: - Cartridge Manager Error

/// Errors that can occur during cartridge operations
public enum CartridgeManagerError: Error, LocalizedError, Sendable {
    case invalidURL(String)
    case invalidResponse
    case notFound(projectId: Int64, screenId: Int64)
    case unauthorized
    case serverError(statusCode: Int)
    case noNetwork
    case timeout
    case networkError(Error)
    case decodingError(Error)
    case persistenceError(Error)

    public var errorDescription: String? {
        switch self {
        case .invalidURL(let url):
            return "Invalid URL: \(url)"
        case .invalidResponse:
            return "Invalid response from server"
        case .notFound(let projectId, let screenId):
            return "Cartridge not found for project \(projectId), screen \(screenId)"
        case .unauthorized:
            return "Unauthorized - token may be expired"
        case .serverError(let statusCode):
            return "Server error: \(statusCode)"
        case .noNetwork:
            return "No network connection"
        case .timeout:
            return "Request timed out"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .decodingError(let error):
            return "Failed to decode cartridge: \(error.localizedDescription)"
        case .persistenceError(let error):
            return "Failed to save cartridge: \(error.localizedDescription)"
        }
    }

    /// Whether this error is recoverable with a retry
    public var isRetryable: Bool {
        switch self {
        case .noNetwork, .timeout, .serverError:
            return true
        default:
            return false
        }
    }

    /// Whether cached data can be used as fallback
    public var canUseCachedFallback: Bool {
        switch self {
        case .noNetwork, .timeout, .serverError:
            return true
        default:
            return false
        }
    }
}
