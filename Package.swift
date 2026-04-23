// swift-tools-version: 6.0

//
//  Package.swift
//  MarqueeFoundation
//
//  Created by Dustin Nielson
//  Copyright 2026 Dustin Nielson
//
//  Unified Swift package for the MVS Marquee platform.
//  Supersedes DataModelKit and MarqueeKit model layers.
//  Provides canonical entity models, cartridge record models,
//  resolved content models, enums, and shared utilities.
//

import PackageDescription

let package = Package(
    name: "MarqueeFoundation",
    platforms: [
        .macOS(.v15),
        .iOS(.v16),
        .tvOS(.v18)
    ],
    products: [
        .library(
            name: "MarqueeFoundation",
            targets: ["MarqueeFoundation"]
        ),
    ],
    dependencies: [
        .package(path: "../LoggingKit"),
    ],
    targets: [
        .target(
            name: "MarqueeFoundation",
            dependencies: ["LoggingKit"],
            path: "Sources/MarqueeFoundation",
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),
    ],
    swiftLanguageModes: [.v5]
)
