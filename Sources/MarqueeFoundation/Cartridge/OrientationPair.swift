//
//  OrientationPair+Convenience.swift
//  MarqueeFoundation
//
//  Convenience extensions for OrientationPair.
//  The base struct is defined in Records/RecordModels.swift.
//

import Foundation

extension OrientationPair {

    /// Select the appropriate MediaFile ID for a given orientation.
    /// Falls back to the other orientation if the preferred is nil.
    public func mediaFileId(for orientation: Orientation) -> Int64? {
        switch orientation {
        case .portrait:
            return portrait ?? landscape
        case .landscape:
            return landscape ?? portrait
        default:
            return landscape ?? portrait
        }
    }

    /// Whether either orientation has a value.
    public var hasValue: Bool {
        portrait != nil || landscape != nil
    }
}
