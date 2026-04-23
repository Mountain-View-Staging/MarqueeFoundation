//
//  SessionModels.swift
//  MarqueeFoundation
//
//  Created by Dustin Nielson
//  Copyright 2026 Dustin Nielson
//
//  Session and presenter models for conference session content.
//  These models handle session data from the cartridge session manifest.
//
//  Version: 1.0.0
//  Schema Version: schemaCartridge.json, schemaSession.json (2026-02)
//

import Foundation

// MARK: - SessionManifestEntry

/// Session content entry in the cartridge manifest.
/// Referenced by ContentItem.sessionTimes[].sessionId.
public struct SessionManifestEntry: Codable, Identifiable, Sendable {
    /// Lookup key (matches SessionTimeSlot.sessionId)
    /// Maps from "id" in JSON
    public let id: Int64

    /// Session title
    public let name: String

    /// Nested metadata containing session details
    public let metaData: SessionMetaData?

    // MARK: Memberwise Initializer

    public init(id: Int64, name: String, metaData: SessionMetaData? = nil) {
        self.id = id
        self.name = name
        self.metaData = metaData
    }

    // MARK: Identifiable

    public var sessionId: Int64 { id }

    // MARK: Forwarded Properties (for API compatibility)

    /// Session description/abstract (forwarded from metaData)
    public var abstract: String? { metaData?.abstract }

    /// Session presenters/speakers (forwarded from metaData)
    public var presenters: [Presenter]? { metaData?.presenters }

    /// Session attributes (forwarded from metaData)
    public var attributes: [SessionAttribute]? { metaData?.attributes }

    // MARK: Computed Properties

    /// Primary presenter (first in list)
    public var primaryPresenter: Presenter? {
        presenters?.first
    }

    /// All presenter names joined
    public var presenterNames: String {
        presenters?.map { $0.displayName }.joined(separator: ", ") ?? ""
    }

    /// Get attribute value by name
    public func attributeValue(for attributeName: String) -> String? {
        attributes?.first { $0.attribute == attributeName }?.value
    }

    /// Session level (e.g., "Intermediate", "Advanced")
    public var sessionLevel: String? {
        attributeValue(for: "Session Level")
    }

    /// Session type (e.g., "Theater", "Workshop")
    public var sessionType: String? {
        attributeValue(for: "Session Type")
    }
}

// MARK: - SessionMetaData

/// Nested metadata for session entries.
public struct SessionMetaData: Codable, Sendable {
    /// Session description/abstract
    public let abstract: String?

    /// Session presenters/speakers
    public let presenters: [Presenter]?

    /// Session attributes (level, type, etc.)
    public let attributes: [SessionAttribute]?

    /// Source ID from external system (e.g., RainFocus)
    public let sourceId: String?

    /// Start time (from attributes)
    public let startTime: Int64?

    /// End time (from attributes)
    public let endTime: Int64?

    // MARK: Memberwise Initializer

    public init(
        abstract: String? = nil,
        presenters: [Presenter]? = nil,
        attributes: [SessionAttribute]? = nil,
        sourceId: String? = nil,
        startTime: Int64? = nil,
        endTime: Int64? = nil
    ) {
        self.abstract = abstract
        self.presenters = presenters
        self.attributes = attributes
        self.sourceId = sourceId
        self.startTime = startTime
        self.endTime = endTime
    }
}

// MARK: - Presenter

/// Session presenter/speaker information.
public struct Presenter: Codable, Sendable {
    /// Speaker's first name
    public let firstName: String?

    /// Speaker's last name
    public let lastName: String?

    /// Speaker's full display name (may be computed)
    public let fullName: String?

    /// Speaker's job title
    public let title: String?

    /// Speaker's company name
    public let company: String?

    /// URL to speaker's photo
    public let photoURL: String?

    /// LinkedIn profile URL
    public let linkedIn: String?

    /// Speaker's role (e.g., "Confirmed Speaker")
    public let roles: String?

    // Alternative field names from RainFocus API
    /// Speaker's job title (alternative field)
    public let jobTitle: String?

    /// Speaker's company name (alternative field)
    public let companyName: String?

    // MARK: Memberwise Initializer

    public init(
        fullName: String?,
        firstName: String? = nil,
        lastName: String? = nil,
        title: String? = nil,
        company: String? = nil,
        photoURL: String? = nil,
        linkedIn: String? = nil,
        roles: String? = nil,
        jobTitle: String? = nil,
        companyName: String? = nil
    ) {
        self.fullName = fullName
        self.firstName = firstName
        self.lastName = lastName
        self.title = title
        self.company = company
        self.photoURL = photoURL
        self.linkedIn = linkedIn
        self.roles = roles
        self.jobTitle = jobTitle
        self.companyName = companyName
    }

    // MARK: Computed Properties

    /// Best available display name
    public var displayName: String {
        if let fullName = fullName, !fullName.isEmpty {
            return fullName
        }
        let first = firstName ?? ""
        let last = lastName ?? ""
        let combined = "\(first) \(last)".trimmingCharacters(in: .whitespaces)
        return combined.isEmpty ? "Unknown Speaker" : combined
    }

    /// Best available job title
    public var displayTitle: String? {
        title ?? jobTitle
    }

    /// Best available company name
    public var displayCompany: String? {
        company ?? companyName
    }

    /// Title and company combined (e.g., "CEO at Acme Corp")
    public var titleAndCompany: String? {
        let t = displayTitle
        let c = displayCompany

        switch (t, c) {
        case (let title?, let company?):
            return "\(title) at \(company)"
        case (let title?, nil):
            return title
        case (nil, let company?):
            return company
        case (nil, nil):
            return nil
        }
    }

    /// Whether this presenter has a photo
    public var hasPhoto: Bool {
        guard let url = photoURL else { return false }
        return !url.isEmpty
    }

    /// Photo URL as URL type
    public var photoURLValue: URL? {
        guard let urlString = photoURL else { return nil }
        return URL(string: urlString)
    }
}

// MARK: - SessionAttribute

/// Generic session attribute (level, type, custom fields).
public struct SessionAttribute: Codable, Sendable {
    /// Attribute identifier/grouping key
    public let attributeId: String?

    /// Attribute name/label
    public let attribute: String

    /// Attribute value
    public let value: String

    // MARK: Memberwise Initializer

    public init(
        attribute: String,
        value: String,
        attributeId: String? = nil
    ) {
        self.attribute = attribute
        self.value = value
        self.attributeId = attributeId
    }
}

// MARK: - Session Display Helpers

extension SessionManifestEntry {
    /// Format session for simple display
    public func formattedForDisplay() -> SessionDisplayInfo {
        SessionDisplayInfo(
            title: name,
            abstract: abstract,
            presenterName: primaryPresenter?.displayName,
            presenterTitle: primaryPresenter?.displayTitle,
            presenterCompany: primaryPresenter?.displayCompany,
            presenterPhotoURL: primaryPresenter?.photoURLValue,
            sessionLevel: sessionLevel,
            sessionType: sessionType,
            allPresenters: presenters ?? []
        )
    }
}

/// Formatted session information for display
public struct SessionDisplayInfo: Sendable {
    public let title: String
    public let abstract: String?
    public let presenterName: String?
    public let presenterTitle: String?
    public let presenterCompany: String?
    public let presenterPhotoURL: URL?
    public let sessionLevel: String?
    public let sessionType: String?
    public let allPresenters: [Presenter]

    /// Whether this session has presenter information
    public var hasPresenter: Bool {
        presenterName != nil
    }

    /// Whether this session has an abstract
    public var hasAbstract: Bool {
        guard let abstract = abstract else { return false }
        return !abstract.isEmpty
    }

    /// Number of presenters
    public var presenterCount: Int {
        allPresenters.count
    }
}

// MARK: - Session Time Helpers

/// Helper struct for working with session times and current state
public struct SessionTimeInfo: Sendable {
    public let session: SessionManifestEntry
    public let timeSlot: SessionTimeSlot
    public let currentTime: Int64

    public init(session: SessionManifestEntry, timeSlot: SessionTimeSlot, currentTime: Int64) {
        self.session = session
        self.timeSlot = timeSlot
        self.currentTime = currentTime
    }

    /// Whether the session is currently active
    public var isActive: Bool {
        timeSlot.isActive(at: currentTime)
    }

    /// Whether the session is in the future
    public var isFuture: Bool {
        guard let start = timeSlot.startTime else { return false }
        return start > currentTime
    }

    /// Whether the session has ended
    public var isPast: Bool {
        guard let end = timeSlot.endTime else { return false }
        return end <= currentTime
    }

    /// Time until session starts (nil if already started or no start time)
    public var timeUntilStart: TimeInterval? {
        guard let start = timeSlot.startTime, start > currentTime else { return nil }
        return TimeInterval(start - currentTime) / 1000
    }

    /// Time remaining in session (nil if not active or no end time)
    public var timeRemaining: TimeInterval? {
        guard isActive, let end = timeSlot.endTime else { return nil }
        return TimeInterval(end - currentTime) / 1000
    }

    /// Progress through session (0.0 to 1.0, nil if not active)
    public var progress: Double? {
        guard isActive,
              let start = timeSlot.startTime,
              let end = timeSlot.endTime,
              end > start else { return nil }

        let elapsed = currentTime - start
        let total = end - start
        return Double(elapsed) / Double(total)
    }
}

// MARK: - Manifest Lookup Helpers

extension Array where Element == SessionManifestEntry {
    /// Find session by ID
    public func session(byId id: Int64) -> SessionManifestEntry? {
        first { $0.sessionId == id }
    }

    /// Find sessions by presenter name (partial match)
    public func sessions(byPresenter name: String) -> [SessionManifestEntry] {
        let lowercaseName = name.lowercased()
        return filter { session in
            session.presenters?.contains { presenter in
                presenter.displayName.lowercased().contains(lowercaseName)
            } ?? false
        }
    }

    /// Find sessions by attribute value
    public func sessions(withAttribute attribute: String, value: String) -> [SessionManifestEntry] {
        filter { session in
            session.attributeValue(for: attribute) == value
        }
    }

    /// Group sessions by attribute
    public func grouped(byAttribute attribute: String) -> [String: [SessionManifestEntry]] {
        var groups: [String: [SessionManifestEntry]] = [:]
        for session in self {
            let value = session.attributeValue(for: attribute) ?? "Other"
            groups[value, default: []].append(session)
        }
        return groups
    }
}
