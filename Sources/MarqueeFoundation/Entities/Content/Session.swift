//
//  Session.swift
//  MarqueeFoundation
//
//  Conference session content from external API.
//  From schemaSession.json.
//
//  Note: This is the canonical entity version (full fields with metaData wrapper).
//  The cartridge record version is SessionRecord (flattened).
//  The resolved manifest version is SessionManifestEntry.
//

import Foundation

// MARK: - Session Entity

public struct Session: MarqueeEntity {
    public let id: Int64
    public let partitionId: Int64
    public let name: String
    public let _type: String
    public let updated: Int64
    public let metaData: EntitySessionMetaData

    public init(
        id: Int64,
        partitionId: Int64,
        name: String,
        _type: String = "session",
        updated: Int64,
        metaData: EntitySessionMetaData
    ) {
        self.id = id
        self.partitionId = partitionId
        self.name = name
        self._type = _type
        self.updated = updated
        self.metaData = metaData
    }
}

// MARK: - EntitySessionMetaData
// Named EntitySessionMetaData to distinguish from CartridgeModels.SessionMetaData

public struct EntitySessionMetaData: Codable, Sendable {
    public let sourceId: String?
    public let sourceName: String?
    public let sourceType: String?
    public let abstract: String?
    public let presenters: [SessionPresenter]?
    public let attributes: [EntitySessionAttribute]?

    public init(
        sourceId: String? = nil,
        sourceName: String? = nil,
        sourceType: String? = nil,
        abstract: String? = nil,
        presenters: [SessionPresenter]? = nil,
        attributes: [EntitySessionAttribute]? = nil
    ) {
        self.sourceId = sourceId
        self.sourceName = sourceName
        self.sourceType = sourceType
        self.abstract = abstract
        self.presenters = presenters
        self.attributes = attributes
    }

    public var resolvedSourceType: SessionSourceType? {
        guard let sourceType else { return nil }
        return SessionSourceType(fromAPIValue: sourceType)
    }
}

// MARK: - SessionPresenter

public struct SessionPresenter: Codable, Sendable {
    public let firstName: String?
    public let lastName: String?
    public let fullName: String?
    public let title: String?
    public let company: String?
    public let jobTitle: String?
    public let companyName: String?
    public let photoURL: String?
    public let linkedIn: String?
    public let roles: String?

    public init(
        firstName: String? = nil,
        lastName: String? = nil,
        fullName: String? = nil,
        title: String? = nil,
        company: String? = nil,
        jobTitle: String? = nil,
        companyName: String? = nil,
        photoURL: String? = nil,
        linkedIn: String? = nil,
        roles: String? = nil
    ) {
        self.firstName = firstName
        self.lastName = lastName
        self.fullName = fullName
        self.title = title
        self.company = company
        self.jobTitle = jobTitle
        self.companyName = companyName
        self.photoURL = photoURL
        self.linkedIn = linkedIn
        self.roles = roles
    }

    /// Best available display name.
    public var displayName: String {
        if let fullName, !fullName.isEmpty { return fullName }
        let first = firstName ?? ""
        let last = lastName ?? ""
        let combined = "\(first) \(last)".trimmingCharacters(in: .whitespaces)
        return combined.isEmpty ? "Unknown" : combined
    }

    /// Best available title (job title or title field).
    public var displayTitle: String? {
        title ?? jobTitle
    }

    /// Best available company name.
    public var displayCompany: String? {
        company ?? companyName
    }
}

// MARK: - EntitySessionAttribute
// Named EntitySessionAttribute to distinguish from CartridgeModels.SessionAttribute.
// Entity version includes attributeId; cartridge version has only attribute + value.

public struct EntitySessionAttribute: Codable, Sendable {
    public let attributeId: String
    public let attribute: String
    public let value: String

    public init(attributeId: String, attribute: String, value: String) {
        self.attributeId = attributeId
        self.attribute = attribute
        self.value = value
    }
}
