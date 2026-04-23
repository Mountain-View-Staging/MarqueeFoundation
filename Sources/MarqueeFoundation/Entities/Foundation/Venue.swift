//
//  Venue.swift
//  MarqueeFoundation
//
//  Physical venue with timezone authority.
//  From schemaVenue.json.
//

import Foundation

// MARK: - Venue Entity

public struct Venue: MarqueeEntity {
    public let id: Int64
    public let partitionId: Int64
    public let name: String
    public let _type: String
    public let updated: Int64
    public let metaData: VenueMetaData

    public init(
        id: Int64,
        partitionId: Int64,
        name: String,
        _type: String = "venue",
        updated: Int64,
        metaData: VenueMetaData
    ) {
        self.id = id
        self.partitionId = partitionId
        self.name = name
        self._type = _type
        self.updated = updated
        self.metaData = metaData
    }
}

// MARK: - VenueMetaData

public struct VenueMetaData: Codable, Sendable {
    public let cityId: Int64
    public let cityName: String
    public let timezone: String
    public let provinceId: Int64?
    public let provinceName: String?
    public let countryId: Int64?
    public let countryName: String?
    public let address1: String?
    public let address2: String?
    public let postalCode: String?

    public init(
        cityId: Int64,
        cityName: String,
        timezone: String,
        provinceId: Int64? = nil,
        provinceName: String? = nil,
        countryId: Int64? = nil,
        countryName: String? = nil,
        address1: String? = nil,
        address2: String? = nil,
        postalCode: String? = nil
    ) {
        self.cityId = cityId
        self.cityName = cityName
        self.timezone = timezone
        self.provinceId = provinceId
        self.provinceName = provinceName
        self.countryId = countryId
        self.countryName = countryName
        self.address1 = address1
        self.address2 = address2
        self.postalCode = postalCode
    }

    /// TimeZone object from IANA timezone string.
    public var timeZone: TimeZone? {
        TimeZone(identifier: timezone)
    }
}
