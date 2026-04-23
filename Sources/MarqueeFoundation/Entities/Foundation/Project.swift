//
//  Project.swift
//  MarqueeFoundation
//
//  Top-level context container; partition key source.
//  From schemaProject.json.
//

import Foundation

// MARK: - Project Entity

public struct Project: MarqueeEntity {
    public let id: Int64
    public let partitionId: Int64
    public let name: String
    public let _type: String
    public let updated: Int64
    public let accessCode: String
    public let metaData: ProjectMetaData

    public init(
        id: Int64,
        partitionId: Int64,
        name: String,
        _type: String = "project",
        updated: Int64,
        accessCode: String,
        metaData: ProjectMetaData
    ) {
        self.id = id
        self.partitionId = partitionId
        self.name = name
        self._type = _type
        self.updated = updated
        self.accessCode = accessCode
        self.metaData = metaData
    }
}

// MARK: - ProjectMetaData

public struct ProjectMetaData: Codable, Sendable {
    public let organizationId: Int64
    public let venueId: Int64
    public let days: [EntityProjectDay]
    public let areas: [Area]?

    public init(
        organizationId: Int64,
        venueId: Int64,
        days: [EntityProjectDay] = [],
        areas: [Area]? = nil
    ) {
        self.organizationId = organizationId
        self.venueId = venueId
        self.days = days
        self.areas = areas
    }
}

// MARK: - EntityProjectDay
// Named EntityProjectDay to distinguish from CartridgeModels.ProjectDay

public struct EntityProjectDay: Codable, Sendable, Equatable {
    public let name: String
    public let currentDay: String
    public let timestamps: EntityProjectDayTimestamps

    public init(name: String, currentDay: String, timestamps: EntityProjectDayTimestamps) {
        self.name = name
        self.currentDay = currentDay
        self.timestamps = timestamps
    }

    /// Start of day as Date
    public var startDate: Date {
        Date(timeIntervalSince1970: TimeInterval(timestamps.startOfDay) / 1000)
    }

    /// End of day as Date
    public var endDate: Date {
        Date(timeIntervalSince1970: TimeInterval(timestamps.endOfDay) / 1000)
    }
}

// MARK: - EntityProjectDayTimestamps

public struct EntityProjectDayTimestamps: Codable, Sendable, Equatable {
    public let startOfDay: Int64
    public let endOfDay: Int64

    public init(startOfDay: Int64, endOfDay: Int64) {
        self.startOfDay = startOfDay
        self.endOfDay = endOfDay
    }
}

// MARK: - Area

public struct Area: Codable, Sendable, Identifiable, Equatable {
    public let id: Int64
    public let name: String

    public init(id: Int64, name: String) {
        self.id = id
        self.name = name
    }
}
