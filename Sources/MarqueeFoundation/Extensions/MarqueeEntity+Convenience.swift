//
//  MarqueeEntity+Convenience.swift
//  MarqueeFoundation
//
//  Convenience extensions for MarqueeEntity types.
//

import Foundation

extension MarqueeEntity {

    /// Last modified date (derived from `updated` Unix ms timestamp).
    public var updatedDate: Date {
        Date(timeIntervalSince1970: TimeInterval(updated) / 1000)
    }

    /// Creation date (derived from `id`, which is a timestamp-based identifier).
    public var createdDate: Date {
        Date(timeIntervalSince1970: TimeInterval(id) / 1000)
    }
}
