//
//  MarqueeLog.swift
//  MarqueeFoundation
//
import OSLog
import LoggingKit

// MARK: - Module-level instance

let mlog = MarqueeLog(
    logger: Logger(subsystem: "com.mvsmarquee.MarqueeFoundation", category: "MarqueeFoundation"),
    projectTag: "MarqueeFoundation"
)
