//
//  MarqueeFoundation.swift
//  MarqueeFoundation
//
//  Unified data model package for the MVS Marquee platform.
//  Supersedes DataModelKit and MarqueeKit model layers.
//

import Foundation

public enum MarqueeFoundation {

    public static let version = "1.0.0"
    public static let buildDate = "2026-03-18"

    // MARK: - API Endpoints

    public static let defaultBaseURL = "https://7yljc24tvm2l66hzbo4voqwsee0novhs.lambda-url.us-west-1.on.aws"
    public static let defaultMediaLibraryURL = "https://s3.us-west-1.amazonaws.com/media-library.mvsmarquee.com"

    // MARK: - Polling Intervals

    public static let recommendedShowTimePollInterval: TimeInterval = 60
    public static let defaultPollInterval: TimeInterval = 300
    public static let defaultConfigPollInterval: TimeInterval = 300
    public static let dashboardStaleThreshold: TimeInterval = 120
    public static let scheduleMonitorInterval: TimeInterval = 10
}
