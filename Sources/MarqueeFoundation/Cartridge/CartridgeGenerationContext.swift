//
//  CartridgeGenerationContext.swift
//  MarqueeFoundation
//
//  Context assembled in Step 1 of cartridge generation.
//  See CARTRIDGE-GENERATOR-SPEC.md §5.2.
//

import Foundation

/// The assembled context for cartridge generation, built from
/// the Screen and its related entities (Project, ProjectConfig, Venue).
///
/// This context provides all the information the generator needs
/// to walk the reference graph and resolve content.
public struct CartridgeGenerationContext: Sendable {
    public let screen: Screen
    public let project: Project
    public let projectConfig: ProjectConfig
    public let venue: Venue
    public let orientation: Orientation
    public let mediaLibraryPath: String
    public let timezone: String
    public let days: [EntityProjectDay]

    public init(
        screen: Screen,
        project: Project,
        projectConfig: ProjectConfig,
        venue: Venue
    ) {
        self.screen = screen
        self.project = project
        self.projectConfig = projectConfig
        self.venue = venue
        self.orientation = Orientation(fromAPIValue: screen.metaData.orientation)
        self.mediaLibraryPath = projectConfig.metaData.mediaLibraryPath
        self.timezone = venue.metaData.timezone
        self.days = project.metaData.days
    }

    /// The opposite orientation (for DemoStation PIP content).
    public var pipOrientation: Orientation {
        switch orientation {
        case .portrait: return .landscape
        case .landscape: return .portrait
        default: return .landscape
        }
    }

    /// Build a media file URL from a filename.
    public func buildURL(fileName: String) -> String {
        "\(mediaLibraryPath)/\(screen.partitionId)/\(fileName)"
    }
}
